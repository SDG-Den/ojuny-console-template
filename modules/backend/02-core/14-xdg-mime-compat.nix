{ ... }:
{
  # ojuny-desktop and the application pages assign the NixOS option path
  # xdg.mime.defaultApplications inside Home Manager. Home Manager exposes the
  # same data as xdg.mimeApps.defaultApplications. This alias keeps the input
  # module valid and writes the mimeapps.list the pages intend.
  flake.modules.homeManager.xdg-mime-compat =
    { config, lib, ... }:
    {
      options.xdg.mime.defaultApplications = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.either lib.types.str (lib.types.listOf lib.types.str)
        );
        default = { };
        description = "Compatibility alias for xdg.mimeApps.defaultApplications.";
      };

      config = lib.mkIf (config.xdg.mime.defaultApplications != { }) {
        xdg.mimeApps.enable = true;
        xdg.mimeApps.defaultApplications = lib.mapAttrs (
          _: value: if builtins.isList value then value else [ value ]
        ) config.xdg.mime.defaultApplications;
      };
    };
}
