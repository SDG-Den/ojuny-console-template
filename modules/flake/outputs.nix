{ inputs, ... }:
{
  flake = {
    nixosModules.default = inputs.ojuny-desktop.nixosModules.default;
    homeManagerModules.default = inputs.ojuny-desktop.homeManagerModules.default;
  };
}
