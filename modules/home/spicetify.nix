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
    # Marketplace can browse extensions/themes/apps/snippets;
    # installing *through* it doesn't work with the flake (upstream limitation).
  };
}
