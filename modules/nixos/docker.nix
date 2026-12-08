{ pkgs, lib, config, ... }:
{
  virtualisation.docker.enable = true;
  environment.systemPackages = [ pkgs.docker-compose ];

  # Let our users talk to the daemon.
  users.users = lib.genAttrs config.myusers (_: {
    extraGroups = [ "docker" ];
  });
}
