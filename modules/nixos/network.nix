{
  networking.networkmanager.enable = true;

  # Dev servers (e.g. `php artisan serve` on 8000).
  networking.firewall.allowedTCPPorts = [ 8000 ];
}
