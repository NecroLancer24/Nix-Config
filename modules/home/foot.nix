{ pkgs, lib, ... }:
{
  # Linux-only terminal; the home module folder is shared with darwin builds.
  programs.foot = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    enable = true;
    settings = {
      main = {
        font = "JetBrainsMono Nerd Font:size=10";
        pad = "8x8";
      };
    };
  };
}
