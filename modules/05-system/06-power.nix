/*
  @menu
  displayname = "Power";
  icon = "preferences-system-power-symbolic";
  order = 50;
  description = "Idle action, idle delay and lid behavior on the console";
  category = "05-System";
*/

{ ... }:
{
  flake.modules.nixos.system-power =
    { ... }:
    {
      config = {
        # @option widget = "dropdown"; label = "Idle action"; group = "Idle"; groupOrder = 10; order = 10; choices = [ "ignore" "poweroff" "reboot" "halt" "suspend" "hibernate" "hybrid-sleep" "suspend-then-hibernate" "lock" "kexec" ]; description = "Logind action after the idle delay. ignore keeps the console awake.";
        desktop.ojuny.console.power.idleAction = "ignore";

        # @option widget = "spin"; label = "Idle delay"; group = "Idle"; groupOrder = 10; order = 20; min = 30; max = 86400; step = 30; unit = "s"; description = "Seconds of inactivity before the idle action runs.";
        desktop.ojuny.console.power.idleDelay = 300;

        # @option widget = "dropdown"; label = "Lid switch"; group = "Lid"; groupOrder = 20; order = 10; choices = [ "ignore" "poweroff" "reboot" "halt" "suspend" "hibernate" "hybrid-sleep" "suspend-then-hibernate" "lock" "kexec" ]; description = "Logind action when the lid closes. ignore is the console default.";
        desktop.ojuny.console.power.lidSwitch = "ignore";
      };
    };
}
