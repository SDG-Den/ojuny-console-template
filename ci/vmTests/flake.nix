{
  description = "ojuny-console-template VM tests CI target";

  inputs.target.url = "path:../..";
  inputs.nixpkgs.follows = "target/nixpkgs";

  outputs =
    { self, target, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
      ];

      mkFull =
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;
          checks = lib.filterAttrs (name: _: name == "casting-vm") (target.checks.${system} or { });
        in
        pkgs.linkFarm "ojuny-console-template-vm-tests-full-${system}" (
          lib.mapAttrsToList (name: check: { inherit name; path = check; }) checks
        );
    in
    {
      hydraJobs = builtins.listToAttrs (
        map (system: {
          name = system;
          value = { full = mkFull system; };
        }) systems
      );
    };
}
