{ flake, pkgs, ... }:
let
  spicePkgs = flake.inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.system};
in
{
  imports = [ flake.inputs.spicetify-nix.homeManagerModules.spicetify ];

  programs.spicetify = {
    enable = true;
    # Spotify is installed by the module - never add pkgs.spotify yourself.
    enabledCustomApps = [ spicePkgs.apps.marketplace ];
    # Comfy theme - installed declaratively; Marketplace stays browse-only.
    theme = spicePkgs.themes.comfy;
    colorScheme = "catppuccin-mocha";
    # Marketplace can browse extensions/themes/apps/snippets;
    # installing *through* it doesn't work with the flake (upstream limitation).
  };
}
