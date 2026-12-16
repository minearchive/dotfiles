# WO Mic client: uses a phone as a virtual microphone over Wi-Fi.
# The audio port (UDP 49152) is opened in hosts/shared/configuration.nix.
{ pkgs, ... }:
{
  home.packages = [ (pkgs.callPackage ../../yumic { }) ];
}
