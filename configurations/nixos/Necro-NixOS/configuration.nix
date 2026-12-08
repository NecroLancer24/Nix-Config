# Machine-specific top-level configuration for Necro-NixOS.
# Hardware settings live in ./hardware-configuration.nix (ported from /etc/nixos).
{ pkgs, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  boot.loader = {
    grub = {
      enable = true;
      device = "nodev";
      efiSupport = true;
      useOSProber = true;
    };
    efi.canTouchEfiVariables = true;
  };

  # Use latest kernel (matches the previous /etc/nixos setup).
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # LUKS swap device (from /etc/nixos/configuration.nix).
  boot.initrd.luks.devices."luks-c0b0d5d2-eb87-49e7-b357-1e7191406f89".device = "/dev/disk/by-uuid/c0b0d5d2-eb87-49e7-b357-1e7191406f89";

  nixpkgs.hostPlatform = "x86_64-linux";
  networking.hostName = "Necro-NixOS";

  # Used for backwards compatibility, please read the changelog before changing.
  system.stateVersion = "26.11";
}
