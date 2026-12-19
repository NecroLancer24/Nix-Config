# This is your nixos configuration.
# For home configuration, see /modules/home/*
{ flake, ... }:
{
  imports = [
    flake.inputs.self.nixosModules.common
    ./audio.nix
    ./docker.nix
    ./locale.nix
    ./network.nix
    ./nix.nix
    ./packages.nix
    ./plymouth.nix
    ./printing.nix
    ./virtualbox.nix
  ];
  services.openssh.enable = true;
  programs.fish.enable = true;
}
