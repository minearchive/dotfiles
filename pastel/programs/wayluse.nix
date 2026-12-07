{ pkgs, inputs, ... }:
let
  wayluse = inputs.wayluse.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  # Computer Use for Wayland. The daemon keeps a persistent proxied session so
  # agents can drive apps without stealing the foreground window.
  home.packages = [ wayluse ];

  systemd.user.services.wayluse = {
    Unit = {
      Description = "Wayluse session daemon";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session-pre.target" ];
    };
    Service = {
      ExecStart = "${wayluse}/bin/wayluse daemon -q";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
