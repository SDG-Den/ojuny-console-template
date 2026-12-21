{ self, inputs, ... }: {

  flake.nixosConfigurations.choomba-console = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      self.modules.nixos.host-imports
    ];
  };

}
