{ self, inputs, ... }: {

  flake.modules.nixos.system-graphics-backend =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      gpuTarget = config.ojuny.gpu;
      generic = gpuTarget == "generic";
      managed = !generic && config.ojuny.hardware.gpu.managed;
      legacyIntel = config.ojuny.gpuIntel.legacy || config.ojuny.hardware.gpu.legacyIntel;
      resolvedGpu = if gpuTarget == "auto" then config.ojuny.hardware.gpu.detected else gpuTarget;
      gpu =
        if generic then
          "generic"
        else if resolvedGpu == "auto" || resolvedGpu == "unknown" then
          "none"
        else
          resolvedGpu;
      effectiveBusIds =
        if gpuTarget == "auto" then config.ojuny.hardware.gpu.busIds else config.ojuny.gpuBusIds;
      nvidiaSelected = lib.elem gpu [
        "nvidia"
        "hybrid-intel-nvidia"
        "hybrid-amd-nvidia"
      ];
      nvidiaBranch =
        if config.ojuny.gpuNvidia.branch == "auto" then
          config.ojuny.hardware.gpu.nvidiaBranch
        else
          config.ojuny.gpuNvidia.branch;
      nvidiaHybrid = lib.elem gpu [
        "hybrid-intel-nvidia"
        "hybrid-amd-nvidia"
      ];
      intelSelected = lib.elem gpu [
        "intel"
        "hybrid-intel-nvidia"
        "hybrid-intel-amd"
      ];
      amdSelected = lib.elem gpu [
        "amd"
        "hybrid-amd-nvidia"
        "hybrid-intel-amd"
      ];
      nouveau = nvidiaBranch == "nouveau";
      nvidiaProprietary = nvidiaSelected && !nouveau;
      amdDriver = if config.ojuny.gpuAmd.legacy then "radeon" else "amdgpu";

      nvidiaPackage =
        if nvidiaBranch == "latest" then
          config.boot.kernelPackages.nvidiaPackages.latest
        else if nvidiaBranch == "legacy_580" then
          config.boot.kernelPackages.nvidiaPackages.legacy_580
        else if nvidiaBranch == "legacy_470" then
          config.boot.kernelPackages.nvidiaPackages.legacy_470
        else if nvidiaBranch == "legacy_390" then
          config.boot.kernelPackages.nvidiaPackages.legacy_390
        else
          config.boot.kernelPackages.nvidiaPackages.production;

      pciAddress =
        busId:
        if lib.hasPrefix "PCI:" busId then
          let
            parts = lib.splitString ":" busId;
            pad = value: lib.fixedWidthString 2 "0" value;
          in
          "0000:${pad (lib.elemAt parts 1)}:${pad (lib.elemAt parts 2)}.${lib.elemAt parts 3}"
        else
          busId;

      pciDriPrime = busId: "pci-" + lib.replaceStrings [ ":" "." ] [ "_" "_" ] (pciAddress busId);

      offloadEnabled =
        !managed
        && (
          (config.ojuny.gpuOffload.enable && lib.hasPrefix "hybrid-" gpu)
          || (
            config.ojuny.gpuMesaOffload.enable
            && lib.elem gpu [
              "intel"
              "amd"
            ]
          )
        );
      offloadNvidia = nvidiaProprietary && config.ojuny.gpuOffload.enable;
      offloadBus =
        if gpu == "hybrid-intel-amd" then
          effectiveBusIds.amd
        else if nvidiaHybrid then
          effectiveBusIds.nvidia
        else
          effectiveBusIds.discrete;

      offloadPackage = pkgs.writeShellApplication {
        name = "ojuny-offload";
        runtimeInputs = [ pkgs.coreutils ];
        text = ''
          if [ "$#" -eq 0 ]; then
            echo "usage: ojuny-offload command [args...]" >&2
            exit 2
          fi
          ${lib.optionalString offloadNvidia ''
            export __NV_PRIME_RENDER_OFFLOAD=1
            export __GLX_VENDOR_LIBRARY_NAME=nvidia
            export __VK_LAYER_NV_optimus=NVIDIA_only
            export __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0
          ''}
          ${lib.optionalString (!offloadNvidia) ''
            pci="${pciAddress offloadBus}"
            vid=$(cat "/sys/bus/pci/devices/$pci/vendor")
            did=$(cat "/sys/bus/pci/devices/$pci/device")
            export DRI_PRIME="${pciDriPrime offloadBus}"
            export MESA_VK_DEVICE_SELECT="''${vid#0x}:''${did#0x}!"
          ''}
          exec "$@"
        '';
      };

      softwareRenderingEnv = {
        LIBGL_ALWAYS_SOFTWARE = "1";
        GALLIUM_DRIVER = "llvmpipe";
        MESA_LOADER_DRIVER_OVERRIDE = "llvmpipe";
        GSK_RENDERER = "cairo";
        WEBKIT_DISABLE_COMPOSITING_MODE = "1";
        VK_DRIVER_FILES = "${pkgs.mesa}/share/vulkan/icd.d/lvp_icd.x86_64.json";
        WLR_RENDERER_ALLOW_SOFTWARE = "1";
        QT_QUICK_BACKEND = "software";
        QSG_RENDER_LOOP = "basic";
      };

      drivers =
        if gpu == "intel" then
          [ "modesetting" ]
        else if gpu == "amd" then
          [ amdDriver ]
        else if gpu == "nvidia" then
          (if nouveau then [ "modesetting" ] else [ "nvidia" ])
        else if gpu == "hybrid-intel-nvidia" then
          (
            if nouveau then
              [ "modesetting" ]
            else
              [
                "modesetting"
                "nvidia"
              ]
          )
        else if gpu == "hybrid-amd-nvidia" then
          (
            if nouveau then
              [ amdDriver ]
            else
              [
                amdDriver
                "nvidia"
              ]
          )
        else if gpu == "hybrid-intel-amd" then
          [
            "modesetting"
            amdDriver
          ]
        else
          [ "modesetting" ];
    in
    {
      options.ojuny.gpu = lib.mkOption {
        type = lib.types.enum [
          "auto"
          "intel"
          "amd"
          "nvidia"
          "hybrid-intel-nvidia"
          "hybrid-amd-nvidia"
          "hybrid-intel-amd"
          "generic"
          "none"
        ];
        default = "auto";
        description = "Graphics vendor and hybrid layout, or auto to read the facter report. Generic uses Mesa and modesetting on unknown hardware without facter detection or software rendering. Drives the kernel video drivers, vendor packages and VA-API backend.";
      };

      options.ojuny.gpuManualEditable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether the manual GPU controls are editable. False when the target is auto or a hardware profile owns the GPU settings.";
      };

      options.ojuny.disableVisualEffects = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Force off blur, shadows, transparency and elevation in mango and DMS.";
      };

      options.ojuny.disableAnimations = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Force off mango animations and DMS animation durations.";
      };

      options.ojuny.gpu32Bit = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Install 32-bit graphics libraries. The hardware profile owns this setting when it sets it.";
      };

      options.ojuny.gpuBusIds = {
        intel = lib.mkOption {
          type = lib.types.str;
          default = "PCI:0:2:0";
        };
        amd = lib.mkOption {
          type = lib.types.str;
          default = "PCI:5:0:0";
        };
        nvidia = lib.mkOption {
          type = lib.types.str;
          default = "PCI:1:0:0";
        };
        discrete = lib.mkOption {
          type = lib.types.str;
          default = "PCI:5:0:0";
          description = "Discrete GPU bus ID used by the Mesa offload wrapper for Intel+Intel and AMD+AMD.";
        };
      };

      options.ojuny.gpuNvidia.branch = lib.mkOption {
        type = lib.types.enum [
          "auto"
          "production"
          "latest"
          "legacy_580"
          "legacy_470"
          "legacy_390"
          "nouveau"
        ];
        default = "auto";
        description = "NVIDIA driver branch. Auto detects legacy Fermi and Kepler branches from the PCI device ID. Production is 595 and latest is 615. Legacy 580 covers Maxwell, Pascal and Volta, legacy 470 covers Kepler, legacy 390 covers Fermi. Nouveau uses Mesa and NVK.";
      };

      options.ojuny.gpuNvidia.open = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Use the open NVIDIA kernel modules. Ignored for legacy 580 and Nouveau.";
      };

      options.ojuny.gpuIntel.legacy = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Use the legacy i965 VA-API stack for Haswell and older Intel graphics.";
      };

      options.ojuny.gpuAmd.legacy = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Use the legacy radeon driver and r600 VA-API for pre-GCN AMD graphics.";
      };

      options.ojuny.gpuAmd.siCik = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Enable amdgpu support for GCN 1.0 and 2.0 cards through the SI and CIK kernel parameters.";
      };

      options.ojuny.gpuAmd.initrd = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Enable the amdgpu kernel module in initrd for AMD graphics.";
      };

      options.ojuny.gpuOffload.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Install the general ojuny-offload command for hybrid graphics.";
      };

      options.ojuny.gpuMesaOffload.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Install the general ojuny-offload command for Intel+Intel or AMD+AMD systems.";
      };

      options.ojuny.gpuCompute = lib.mkOption {
        type = lib.types.enum [
          "none"
          "amd-instinct"
          "nvidia-datacenter"
          "intel-datacenter"
        ];
        default = "none";
        description = "Optional compute accelerator. Installs ROCm, CUDA or oneAPI without changing the display GPU.";
      };

      config = {

        ojuny.hardware.gpu.detected = lib.mkIf generic (lib.mkForce "unknown");
        ojuny.hardware.gpu.managed = lib.mkIf generic (lib.mkForce false);
        ojuny.hardware.gpu.source = lib.mkIf generic (lib.mkForce "unknown");
        ojuny.hardware.gpu.legacyIntel = lib.mkIf generic (lib.mkForce false);

        hardware.facter.reportPath = lib.mkIf generic (lib.mkForce null);
        hardware.graphics.enable = lib.mkIf (!managed && generic) (lib.mkDefault true);
        hardware.amdgpu.initrd.enable = lib.mkIf (
          !managed && amdSelected && config.ojuny.gpuAmd.initrd && !config.ojuny.gpuAmd.legacy
        ) true;

        ojuny.hardware.gpu.busIds = lib.mkDefault {
          intel = "PCI:0:2:0";
          amd = "PCI:5:0:0";
          nvidia = "PCI:1:0:0";
          discrete = "PCI:5:0:0";
        };

        ojuny.gpuManualEditable = !managed && gpuTarget != "auto";

        hardware.graphics.enable32Bit = lib.mkIf (!managed) (lib.mkDefault config.ojuny.gpu32Bit);

        hardware.cpu.intel.updateMicrocode =
          if pkgs.stdenv.hostPlatform.isx86 then true else lib.mkForce false;
        hardware.cpu.amd.updateMicrocode =
          if pkgs.stdenv.hostPlatform.isx86 then true else lib.mkForce false;

        # Intel media packages are derived from the Intel legacy switch.
        hardware.graphics.extraPackages = lib.mkMerge [
          (
            lib.mkIf (!managed && intelSelected) (
              lib.mkDefault (
                if legacyIntel then
                  [ pkgs.intel-vaapi-driver ]
                else
                  [
                    pkgs.intel-media-driver
                    pkgs.vpl-gpu-rt
                    pkgs.intel-compute-runtime
                  ]
              )
            )
          )
          (
            lib.mkIf (!managed && generic) (lib.mkAfter [
              pkgs.mesa
              pkgs.libva
              pkgs.vulkan-loader
            ])
          )
        ];

        # Intel GuC is derived from the selected Intel path and the legacy switch.
        boot.kernelParams = lib.mkIf (
          !managed && intelSelected && !legacyIntel && config.ojuny.hardware.detectedProfile == "unmatched"
        ) [ "i915.enable_guc=3" ];

        boot.extraModprobeConfig =
          lib.mkIf (!managed && amdSelected && config.ojuny.gpuAmd.siCik && !config.ojuny.gpuAmd.legacy)
            ''
              options amdgpu si_support=1 cik_support=1
              options radeon si_support=0 cik_support=0
            '';

        # NVIDIA
        hardware.nvidia.package = lib.mkIf (
          !managed
          && (nvidiaProprietary || (config.ojuny.gpuCompute == "nvidia-datacenter" && !nvidiaSelected))
        ) (if nvidiaProprietary then nvidiaPackage else config.boot.kernelPackages.nvidiaPackages.dc);
        hardware.nvidia.nvidiaSettings = lib.mkIf (!managed && nvidiaProprietary) false;
        hardware.nvidia.open = lib.mkIf (!managed && nvidiaProprietary) (
          config.ojuny.gpuNvidia.open && lib.elem nvidiaBranch [ "production" "latest" ]
        );
        hardware.nvidia.modesetting.enable = lib.mkIf (!managed && nvidiaProprietary) true;

        hardware.nvidia.prime.offload.enable = lib.mkIf (
          !managed && nvidiaHybrid && nvidiaProprietary
        ) config.ojuny.gpuOffload.enable;
        hardware.nvidia.prime.nvidiaBusId = lib.mkIf (
          !managed && nvidiaHybrid && nvidiaProprietary
        ) effectiveBusIds.nvidia;
        hardware.nvidia.prime.intelBusId = lib.mkIf (
          !managed && nvidiaHybrid && nvidiaProprietary && gpu == "hybrid-intel-nvidia"
        ) effectiveBusIds.intel;
        hardware.nvidia.prime.amdgpuBusId = lib.mkIf (
          !managed && nvidiaHybrid && nvidiaProprietary && gpu == "hybrid-amd-nvidia"
        ) effectiveBusIds.amd;

        services.xserver.videoDrivers = lib.mkIf (!managed) (lib.mkDefault drivers);

        environment.sessionVariables = lib.mkMerge [
          (lib.mkIf (gpu == "none") softwareRenderingEnv)
          (lib.mkIf (intelSelected && legacyIntel) softwareRenderingEnv)
          (lib.mkIf (gpu != "none" && !(intelSelected && legacyIntel)) {
            QSG_RENDER_LOOP = "threaded";
          })
          (lib.mkIf intelSelected {
            LIBVA_DRIVER_NAME = if legacyIntel then "i965" else "iHD";
          })
          (lib.mkIf (!intelSelected && amdSelected) {
            LIBVA_DRIVER_NAME = if config.ojuny.gpuAmd.legacy then "r600" else "radeonsi";
          })
        ];

        environment.systemPackages =
          lib.optionals offloadEnabled [ offloadPackage ]
          ++ lib.optionals (config.ojuny.gpuCompute == "amd-instinct") [
            pkgs.rocmPackages.clr
            pkgs.rocmPackages.rocblas
            pkgs.rocmPackages.hipblas
            pkgs.rocmPackages.rocminfo
            pkgs.rocmPackages.rocm-smi
          ]
          ++ lib.optionals (config.ojuny.gpuCompute == "nvidia-datacenter") [
            pkgs.cudaPackages.cudatoolkit
            pkgs.cudaPackages.cudnn
          ]
          ++ lib.optionals (config.ojuny.gpuCompute == "intel-datacenter") [
            pkgs.intel-compute-runtime
            pkgs.level-zero
            pkgs.intel-oneapi-toolkit
            pkgs.clinfo
          ];

        users.groups.render = lib.mkIf (config.ojuny.gpuCompute == "amd-instinct") { };
        users.groups.video = lib.mkIf (config.ojuny.gpuCompute == "amd-instinct") { };

        assertions = lib.optional (config.ojuny.gpuCompute == "nvidia-datacenter" && nvidiaSelected) {
          assertion = false;
          message = "ojuny.gpuCompute = nvidia-datacenter cannot share the display with an NVIDIA display GPU. Select an Intel or AMD display GPU.";
        };

      };

    };

}
