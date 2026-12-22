/*
  @menu
  displayname = "Compatibility";
  icon = "applications-wine-symbolic";
  order = 20;
  description = "Proton, DXVK-Sarek and GameMode";
  category = "03-Steam";
*/

{ self, ... }:
{
  flake.modules.nixos.console-compat = { ... }: {
    imports = [ self.modules.nixos.console-compat-backend ];

    config = {
      # @option widget = "switch"; label = "Proton GE"; group = "Compatibility tools"; groupOrder = 10; order = 10; description = "Add the community Proton GE build to Steam Play. Select it per game under Properties > Compatibility.";
      ojuny.console.compat.protonGE = true;

      # @option widget = "switch"; label = "Proton-CachyOS"; group = "Compatibility tools"; groupOrder = 10; order = 15; description = "Add the Proton-CachyOS prebuilt build to Steam Play. Select it per game under Properties > Compatibility.";
      ojuny.console.compat.protonCachy = false;

      # @option widget = "switch"; label = "DXVK-Sarek (legacy GPUs)"; group = "Compatibility tools"; groupOrder = 10; order = 20; description = "Add DW-Proton, which bundles DXVK-Sarek for Vulkan 1.1 and 1.2 GPUs. Select it per game.";
      ojuny.console.compat.dxvkSarek = false;

      # @option widget = "switch"; label = "Steam Input on Wayland"; group = "Input"; groupOrder = 20; order = 10; description = "Load the extest library into Steam so Steam Input translates X11 input events to uinput events on Wayland.";
      ojuny.console.compat.extest = true;

      # @option widget = "switch"; label = "GameMode"; group = "Performance"; groupOrder = 30; order = 10; description = "Let games request a temporary performance profile for the CPU governor, niceness and IO priority.";
      ojuny.console.compat.gamemode = true;

      # @option widget = "switch"; label = "Remote Play firewall"; group = "Network"; groupOrder = 40; order = 10; description = "Open the Steam Remote Play ports on the local network.";
      desktop.ojuny.console.steam.remotePlay = true;

      # @option widget = "switch"; label = "LAN game transfers"; group = "Network"; groupOrder = 40; order = 20; description = "Allow Steam to copy game downloads between PCs on the local network.";
      programs.steam.localNetworkGameTransfers.openFirewall = true;

      # @option widget = "switch"; label = "Dedicated server firewall"; group = "Network"; groupOrder = 40; order = 30; advanced = true; description = "Open the ports used by hosted game servers.";
      programs.steam.dedicatedServer.openFirewall = false;
    };
  };
}
