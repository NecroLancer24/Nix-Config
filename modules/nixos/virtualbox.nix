{ lib, config, ... }:
{
  # Kernel modules and the vboxusers group can only come from the system;
  # the GUI itself is installed in the user profile (modules/home/packages.nix).
  virtualisation.virtualbox.host.enable = true;
  # USB 2.0/3.0 passthrough needs the Oracle Extension Pack (unfree license).
  virtualisation.virtualbox.host.enableExtensionPack = true;

  users.users = lib.genAttrs config.myusers (_: {
    extraGroups = [ "vboxusers" ];
  });
}
