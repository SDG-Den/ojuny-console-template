{ inputs, self, ... }:
{
  perSystem = { pkgs, ... }: {
    checks.template =
      let
        checkSrc = pkgs.runCommand "check-template-src" { } ''
          mkdir -p $out
          cp ${../../scripts/check-template.py} $out/check-template.py
          cp ${../../scripts/flake_structure.py} $out/flake_structure.py
        '';
      in
      pkgs.runCommand "check-template-static"
        {
          nativeBuildInputs = [ pkgs.python3 ];
        }
        ''
          python3 ${checkSrc}/check-template.py --root ${../..} --static
          touch $out
        '';

    checks.module-tree-current =
      pkgs.runCommand "check-module-tree"
        {
          nativeBuildInputs = [ pkgs.diffutils ];
        }
        ''
          cp -r ${../..} work
          chmod -R u+w work
          cd work
          sh scripts/gen-module-tree.sh
          diff -u ${../..}/docs/module-tree.md docs/module-tree.md
          touch $out
        '';

    checks.patch-shape =
      let
        source = pkgs.lib.cleanSource ../..;
      in
      pkgs.runCommand "check-patch-shape"
        {
          nativeBuildInputs = [ pkgs.python3 ];
        }
        ''
          python3 ${source}/tests/check-patch-shape.py --root ${source} --registry ${inputs.ojuny-patches}
          touch $out
        '';

    checks.casting-scripts =
      pkgs.runCommand "check-casting-scripts"
        {
          nativeBuildInputs = [
            pkgs.bash
            pkgs.python3
          ];
        }
        ''
          export PYTHONPYCACHEPREFIX=$TMPDIR/pycache
          python3 -m py_compile \
            ${../../scripts/ojuny-console-cast-player.py} \
            ${../../scripts/ojuny-console-cast-manager.py} \
            ${../../scripts/ojuny-console-miracast-sinkctl.py} \
            ${../../scripts/ojuny-console-yt-cast.py}
          bash -n ${../../scripts/ojuny-console-uxplay.sh}
          bash -n ${../../scripts/ojuny-console-miracast-check.sh}
          touch $out
        '';

    checks.casting-packages =
      let
        testPkgs = pkgs.extend (
          _final: prev:
          let
            mkStub = name: prev.writeShellScriptBin name "exit 0";
            mkMainStub =
              name:
              (mkStub name).overrideAttrs (old: {
                meta = (old.meta or { }) // {
                  mainProgram = name;
                };
              });
          in
          {
            uxplay = mkStub "uxplay";
            librespot = mkMainStub "librespot";
            shairport-sync = mkMainStub "shairport-sync";
            mpv = mkStub "mpv";
            yt-dlp = mkStub "yt-dlp";
            xdotool = mkStub "xdotool";
            miraclecast = mkStub "miraclecast";
            iw = mkStub "iw";
          }
        );
        castPlayer = import ../../packages/cast-player.nix { pkgs = testPkgs; };
        castManager = import ../../packages/cast-manager.nix {
          pkgs = testPkgs;
          steam = testPkgs.writeShellScriptBin "steam" "exit 0";
          player = castPlayer;
        };
        uxplay = import ../../packages/uxplay.nix {
          pkgs = testPkgs;
          name = "Test Console";
        };
        ytCast = import ../../packages/yt-cast.nix {
          pkgs = testPkgs;
          name = "Test Console";
        };
        miracast = import ../../packages/miracast.nix {
          pkgs = testPkgs;
          name = "Test Console";
        };
      in
      pkgs.runCommand "check-casting-packages"
        {
          buildInputs = [
            castPlayer
            castManager
            uxplay
            ytCast
            miracast.check
            miracast.sinkctl
          ];
        }
        ''
          touch $out
        '';

    checks.casting-config =
      let
        host = self.nixosConfigurations.ojuny.config;
        requiredServices = [
          "ojuny-console-cast-manager"
          "ojuny-console-cast-shortcut-youtube"
          "ojuny-console-librespot"
          "ojuny-console-shairport-sync"
          "ojuny-console-uxplay"
          "ojuny-console-yt-cast"
        ];
        requiredPorts = [
          4070
          5000
          7000
          7001
          7002
          8099
        ];
        missingServices = builtins.filter (
          name: !(host.systemd.user.services ? ${name})
        ) requiredServices;
        missingPorts = builtins.filter (
          port: !(builtins.elem port host.networking.firewall.allowedTCPPorts)
        ) requiredPorts;
        missingOptions = builtins.filter (
          name: !(host.ojuny.console.casting ? ${name})
        ) [
          "enable"
          "name"
          "airplay"
          "youtubeDial"
          "spotify"
          "airplayAudio"
          "miracast"
          "miracastInterface"
        ];
        missingDefaultTarget = builtins.filter (
          name:
          !(builtins.elem "default.target" (host.systemd.user.services.${name}.wantedBy or [ ]))
        ) requiredServices;
        graphicalTargetUnits = builtins.filter (
          name:
          builtins.elem "graphical-session.target" (
            host.systemd.user.services.${name}.wantedBy or [ ]
          )
        ) requiredServices;
      in
      if missingServices != [ ] then
        throw "casting services missing: ${builtins.concatStringsSep ", " missingServices}"
      else if missingPorts != [ ] then
        throw "casting firewall ports missing: ${builtins.concatStringsSep ", " (map toString missingPorts)}"
      else if missingOptions != [ ] then
        throw "casting options missing: ${builtins.concatStringsSep ", " missingOptions}"
      else if missingDefaultTarget != [ ] then
        throw "casting services not wanted by default.target: ${builtins.concatStringsSep ", " missingDefaultTarget}"
      else if graphicalTargetUnits != [ ] then
        throw "casting services must not be wanted by graphical-session.target: ${builtins.concatStringsSep ", " graphicalTargetUnits}"
      else
        pkgs.runCommand "check-casting-config" { } ''
          touch $out
        '';

    checks.casting-vm =
      let
        fakeProc = pkgs.writeText "ojuny-fake-proc.py" ''
          import ctypes
          import sys
          import time
          ctypes.CDLL(None).prctl(15, sys.argv[1].encode("utf-8"), 0, 0, 0)
          time.sleep(float(sys.argv[2]))
        '';
        overlay =
          _final: prev:
          let
            mkStub = name: prev.writeShellScriptBin name "exit 0";
            mkMainStub =
              name:
              (mkStub name).overrideAttrs (old: {
                meta = (old.meta or { }) // {
                  mainProgram = name;
                };
              });
          in
          {
            uxplay = prev.writeShellScriptBin "uxplay" ''
              touch /tmp/uxplay.started
              trap 'exit 0' TERM INT
              while true; do sleep 1; done
            '';
            librespot = mkMainStub "librespot";
            shairport-sync = mkMainStub "shairport-sync";
            mpv = prev.writeShellScriptBin "mpv" ''
              echo "$@" >> /tmp/casting-mpv.log
              touch /tmp/casting-mpv.started
              trap 'exit 0' TERM INT
              while true; do sleep 1; done
            '';
            yt-dlp = mkStub "yt-dlp";
            xdotool = prev.writeShellScriptBin "xdotool" ''
              echo "$@" >> /tmp/casting-xdotool.log
              if [ "$1" = "search" ]; then echo 12345; fi
              exit 0
            '';
            miraclecast = mkStub "miraclecast";
            iw = mkStub "iw";
          };
        steamBase = pkgs.writeShellScriptBin "steam" ''
          echo "$@" >> /tmp/casting-steam.log
          if [ -n "''${OJUNY_CAST_PLAYER_EXE:-}" ]; then
            exec "''${OJUNY_CAST_PLAYER_EXE}"
          fi
        '';
        steamStub = steamBase.overrideAttrs (old: {
          passthru = (old.passthru or { }) // {
            override = _: steamBase;
          };
        });
      in
      (pkgs.testers.nixosTest {
        name = "ojuny-console-casting";
        nodes.machine =
          { lib, ... }:
          {
            imports = [ self.modules.nixos.applications-casting ];
            options.desktop.ojuny.console.enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Test stub for the console session switch.";
            };
            config = {
              system.stateVersion = "26.11";
              fileSystems."/" = {
                device = "/dev/vda1";
                fsType = "ext4";
              };
              networking.hostName = "cast-test";
              nixpkgs.overlays = [ overlay ];
              programs.steam.package = steamStub;
              desktop.ojuny.console.enable = true;
              users.users.player = {
                isNormalUser = true;
                uid = 1000;
                group = "users";
                linger = true;
              };
              systemd.user.targets.graphical-session = {
                description = "Graphical session";
              };
              environment.systemPackages = with pkgs; [
                curl
                procps
                python3
                socat
                util-linux
              ];
            };
          };
        testScript = ''
          machine.wait_for_unit("multi-user.target")
          machine.wait_for_file("/run/user/1000/systemd/private")
          machine.succeed("install -d -o player -g users /run/user/1000/ojuny-console-cast")
          machine.succeed("printf 'TESTSCREEN\\n' > /run/user/1000/ojuny-console-cast/screen.id")
          machine.succeed("printf 'TESTSECRET\\n' > /run/user/1000/ojuny-console-cast/screen.secret")
          machine.succeed("printf '{\"video_id\":\"dQw4w9WgXcQ\",\"current_time\":0}\\n' > /run/user/1000/ojuny-console-cast/youtube.json")
          machine.succeed("chown -R player:users /run/user/1000/ojuny-console-cast")
          machine.succeed("runuser -u player -- env XDG_RUNTIME_DIR=/run/user/1000 systemctl --user start ojuny-console-cast-manager ojuny-console-yt-cast ojuny-console-uxplay ojuny-console-librespot ojuny-console-shairport-sync")
          machine.wait_until_succeeds("runuser -u player -- env XDG_RUNTIME_DIR=/run/user/1000 systemctl --user is-active ojuny-console-cast-manager", timeout=30)
          machine.wait_until_succeeds("runuser -u player -- env XDG_RUNTIME_DIR=/run/user/1000 systemctl --user is-active ojuny-console-yt-cast", timeout=30)
          machine.wait_until_succeeds("runuser -u player -- env XDG_RUNTIME_DIR=/run/user/1000 systemctl --user is-active ojuny-console-uxplay", timeout=30)
          machine.succeed("runuser -u player -- env XDG_RUNTIME_DIR=/run/user/1000 systemctl --user cat ojuny-console-librespot ojuny-console-shairport-sync ojuny-console-cast-shortcut-youtube >/dev/null")
          machine.succeed("runuser -u player -- env XDG_RUNTIME_DIR=/run/user/1000 systemd-run --user --unit=fake-steam --setenv=DISPLAY=:0 ${pkgs.python3}/bin/python3 ${fakeProc} steam 600")
          machine.succeed("runuser -u player -- env XDG_RUNTIME_DIR=/run/user/1000 systemd-run --user --unit=fake-gamescope --setenv=DISPLAY=:0 ${pkgs.python3}/bin/python3 ${fakeProc} gamescope-wl 600")
          machine.wait_until_succeeds("test -f /tmp/uxplay.started", timeout=20)
          machine.wait_until_succeeds("curl -fs http://127.0.0.1:8099/ssdp/device-desc.xml | grep -q 'urn:dial-multiscreen-org:device:dial:1'", timeout=30)
          machine.wait_for_file("/run/user/1000/ojuny-console-cast/control.sock")
          machine.succeed("printf 'activate youtube\\n' | socat - UNIX-CONNECT:/run/user/1000/ojuny-console-cast/control.sock")
          machine.wait_until_succeeds("test -f /tmp/casting-mpv.started", timeout=30)
          machine.succeed("grep -q 'steam://rungameid/' /tmp/casting-steam.log")
          machine.succeed("grep -q 'youtube.com/watch?v=dQw4w9WgXcQ' /tmp/casting-mpv.log")
          machine.succeed("test -f /run/user/1000/ojuny-console-cast/player.pid")
          machine.succeed("printf 'deactivate youtube\\n' | socat - UNIX-CONNECT:/run/user/1000/ojuny-console-cast/control.sock")
          machine.wait_until_succeeds("grep -q 'windowactivate' /tmp/casting-xdotool.log", timeout=15)
          machine.succeed("kill -TERM $(cat /run/user/1000/ojuny-console-cast/player.pid)")
          machine.wait_until_succeeds("test ! -e /run/user/1000/ojuny-console-cast/player.pid", timeout=15)
        '';
      }).overrideTestDerivation (test: test // { name = "ojuny-console-casting"; });
  };
}
