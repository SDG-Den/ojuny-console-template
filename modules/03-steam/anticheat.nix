/*
  @menu
  displayname = "Anti-cheat";
  icon = "security-medium-symbolic";
  order = 40;
  description = "Easy Anti-Cheat and BattlEye. Linux support is opted in by each game developer, and Steam installs the Proton EasyAntiCheat Runtime and Proton BattlEye Runtime under Library > Tools. EACv2 uses eBPF and boot-chain verification: CachyOS-signed kernel and systemd-boot, Secure Boot with the CachyOS EAC CA, TPM 2.0 measured boot, IOMMU, lockdown integrity, signed modules, kexec disabled and BPF LSM active.";
  category = "03-Steam";
*/

{ self, ... }:
{
  flake.modules.nixos.console-anticheat = { ... }: {
    imports = [ self.modules.nixos.console-anticheat-backend ];

    config = {
      # @option widget = "switch"; label = "Runtime preparation"; group = "Runtime"; groupOrder = 10; order = 10; description = "Apply the device settings below. It does not enable EAC or BattlEye per game; the developer must ship the Linux module and Steam must install the matching runtime.";
      ojuny.console.anticheat.enable = true;

      # @option widget = "switch"; label = "Unprivileged user namespaces"; group = "Runtime"; groupOrder = 10; order = 20; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Set user.max_user_namespaces to 2147483647. Proton and the EAC/BattlEye runtimes create user namespaces to sandbox the game.";
      ojuny.console.anticheat.userNamespaces = true;

      # @option widget = "switch"; label = "32-bit graphics"; group = "Runtime"; groupOrder = 10; order = 30; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Install the 32-bit graphics libraries Proton needs for many games and for the Windows anti-cheat client inside the prefix.";
      ojuny.console.anticheat.thirtyTwoBit = true;

      # @option widget = "switch"; label = "Raise max map count"; group = "Runtime"; groupOrder = 10; order = 40; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Set vm.max_map_count to 1048576 for large games and the anti-cheat client.";
      ojuny.console.anticheat.maxMapCount = true;

      # @option widget = "switch"; label = "EACv2 boot mode"; group = "EACv2"; groupOrder = 20; order = 10; advanced = true; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Install the CachyOS-signed EAC kernel and systemd-boot as an eac-gaming specialisation, and enable Epic's EAC compatibility service. Requires Secure Boot, TPM 2.0 measured boot, IOMMU, the CachyOS EAC CA in db, and signed modules only. The CachyOS module sets lockdown=integrity, kexec_load_disabled=1 and the BPF LSM; EACv2 uses eBPF, not a kernel module. It replaces Lanzaboote while enabled. Back up boot files and keep a recovery method first.";
      ojuny.console.anticheat.eacV2 = false;

      # @option widget = "switch"; label = "Proton log"; group = "Diagnostics"; groupOrder = 30; order = 10; advanced = true; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Export PROTON_LOG=1 so Proton writes steam-<appid>.log to the home directory. Use it when an EAC or BattlEye game fails to start; turn it off afterwards.";
      ojuny.console.anticheat.protonLog = false;
    };
  };
}
