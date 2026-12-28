craftapps:
{
  config,
  lib,
  ...
}:

let
  cfg = config.programs.craftapps;
  systemFonts = "/run/current-system/sw/share/X11/fonts";
in
{
  imports = [ (import ./system.nix craftapps) ];

  options.programs.craftapps.linkFonts = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = ''
      Provide the system fonts in /usr/share/fonts. The apps' text tools look
      for fonts only there and do not use fontconfig.
    '';
  };

  config = lib.mkIf (cfg.enable && cfg.linkFonts) {
    fonts.fontDir.enable = true;
    # A real folder: bubblewrap, which WebKitGTK 6.0 apps use, can fail on a symlink here (#72).
    # L, not L+: L+ deletes what is in its place.
    systemd.tmpfiles.rules = [
      "d /usr/share 0755 root root -"
      "d /usr/share/fonts 0755 root root -"
      "L /usr/share/fonts/system - - - - ${systemFonts}"
    ];
    # Earlier versions made the folder itself a symlink, which tmpfiles does not replace.
    system.activationScripts.craftappsFonts = ''
      if [ "$(readlink /usr/share/fonts)" = ${systemFonts} ]; then
        rm /usr/share/fonts
      fi
    '';
  };
}
