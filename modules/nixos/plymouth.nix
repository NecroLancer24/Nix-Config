{ pkgs, ... }:
{
  boot.plymouth = {
    enable = true;
    # Catppuccin Mocha splash - the NixOS logo is injected into it
    # automatically by the NixOS Plymouth module.
    theme = "catppuccin-mocha";
    themePackages = [ (pkgs.catppuccin-plymouth.override { variant = "mocha"; }) ];
  };

  # Keep the boot quiet so the splash - and the LUKS password prompt
  # drawn through it - is actually visible.
  boot.kernelParams = [ "quiet" "splash" ];
}
