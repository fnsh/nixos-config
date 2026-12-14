{
  config,
  pkgs,
  ...
}:
let
  psql = "${config.services.postgresql.finalPackage}/bin/psql";
in
{
  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_19;
    initdbArgs = [
      "--data-checksums"
      "--encoding=UTF8"
      "--locale=C"
      "--locale-provider=builtin"
      "--builtin-locale=C.UTF-8"
    ];
    ensureDatabases = [ "nodes" ];
    ensureUsers = [ { name = "fastd-onboarding"; } ];
  };

  systemd.services.nodes-db-schema = {
    description = "Create the tables of the nodes database";
    wantedBy = [ "multi-user.target" ];
    after = [ "postgresql.target" ];
    requires = [ "postgresql.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "postgres";
      ExecStart = "${psql} -v ON_ERROR_STOP=1 -d nodes -f ${./nodes-db.sql}";
    };
  };
}
