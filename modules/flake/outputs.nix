{ inputs, ... }:
{
  flake = {
    nixosModules.default = inputs.ojuny-console-desktop.nixosModules.default;
    homeManagerModules.default = inputs.ojuny-console-desktop.homeManagerModules.default;
  };
}
