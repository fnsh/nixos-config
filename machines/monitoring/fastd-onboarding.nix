{ pkgs, lib, ... }:
let
  port = 21809;
  ingest = pkgs.writers.writePython3 "fastd-onboarding" {
    libraries = [ pkgs.python3Packages.psycopg ];
  } (builtins.readFile ./fastd-onboarding.py);
in
{
  users.groups.fastd-onboarding = { };
  users.users.fastd-onboarding = {
    isSystemUser = true;
    group = "fastd-onboarding";
  };

  systemd.services.fastd-onboarding = {
    description = "fastd onboarding report ingest";
    wantedBy = [ "multi-user.target" ];
    after = [ "nodes-db-schema.service" ];
    requires = [ "nodes-db-schema.service" ];
    serviceConfig = {
      ExecStart = "${ingest} ${toString port}";
      User = "fastd-onboarding";
      Restart = "always";
    };
  };

  services.nginx.virtualHosts."collector.monitoring.htz.nbg.infra.as62028.de".locations."= /fastd-onboarding/report" =
    {
      proxyPass = "http://127.0.0.1:${toString port}/report";
      extraConfig = ''
        client_max_body_size 16k;
        ${lib.concatMapStrings (id: "allow ${lib.fnsh.gwAddr6 id};\n") (lib.range 1 8)}
        deny all;
      '';
    };
}
