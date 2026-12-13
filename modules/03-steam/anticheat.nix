/*
  @menu
  displayname = "Anti-cheat";
  icon = "security-medium-symbolic";
  order = 40;
  description = "Runtime settings for Linux-native EAC and BattlEye";
  category = "03-Steam";
*/

{ self, ... }:
{
  flake.modules.nixos.console-anticheat = { ... }: {
    imports = [ self.modules.nixos.console-anticheat-backend ];

    config = {
      # @option widget = "switch"; label = "Anti-cheat runtime"; group = "Runtime"; groupOrder = 10; order = 10; description = "Apply the kernel and runtime settings used by Linux-native EAC and BattlEye titles. Steam still downloads the anti-cheat runtime per game.";
      ojuny.console.anticheat.enable = true;

      # @option widget = "switch"; label = "Unprivileged user namespaces"; group = "Runtime"; groupOrder = 10; order = 20; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Required by pressure-vessel and some anti-cheat runtimes.";
      ojuny.console.anticheat.userNamespaces = true;

      # @option widget = "switch"; label = "32-bit graphics"; group = "Runtime"; groupOrder = 10; order = 30; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Install the 32-bit graphics libraries many anti-cheat runtimes and older games need.";
      ojuny.console.anticheat.thirtyTwoBit = true;

      # @option widget = "switch"; label = "Raise max map count"; group = "Runtime"; groupOrder = 10; order = 40; visibleWhen.path = "ojuny.console.anticheat.enable"; visibleWhen.equals = true; description = "Raise vm.max_map_count for games and runtimes that need many memory mappings.";
      ojuny.console.anticheat.maxMapCount = true;
    };
  };
}
