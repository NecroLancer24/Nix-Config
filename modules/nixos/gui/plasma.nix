{ pkgs, ... }:
{
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  environment.sessionVariables.TERMINAL = "foot";

  # Minimal Plasma: drop the full KDE application suite.
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    akregator
    discover
    dragon
    elisa
    kate
    kdenlive
    kdeconnect-kde
    kget
    khelpcenter
    kmail
    kmix
    kontact
    konversation
    krdc
    krfb
    ktorrent
    okular
    sweeper
  ];
}
