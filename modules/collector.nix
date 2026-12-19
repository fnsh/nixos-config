{ config, pkgs, ... }:
{
  age.secrets.monitoring_ingress = {
    file = ../secrets/monitoring_ingress.age;
    mode = "666";
  };

  services.opentelemetry-collector = {
    enable = true;
    package = pkgs.opentelemetry-collector-contrib;

    settings = {
      extensions."basicauth/client".client_auth = {
        username = "ffda-metrics";
        password_file = config.age.secrets.monitoring_ingress.path;
      };

      receivers.host_metrics = {
        collection_interval = "60s";
        scrapers = {
          cpu.metrics."system.cpu.time".attributes = [
            "cpu"
            "state"
          ];
          disk = { };
          load = { };
          filesystem = { };
          memory = { };
          network = {
            metrics."system.network.conntrack.max".enabled = true;
            metrics."system.network.conntrack.count".enabled = true;
          };
          paging = { };
          process = {
            include = {
              match_type = "regexp";
              names = [
                "bird"
                "fastd"
                "kea"
                "unbound"
                "radvd"
                "yanic"
                "nginx"
                "otelcol"
                "victoria"
                "grafana"
                "postgres"
                "martin"
                "avis"
              ];
            };
            metrics = {
              "process.disk.io".enabled = false;
              "process.memory.virtual".enabled = false;
              "process.threads".enabled = true;
              "process.context_switches".enabled = true;
            };
            resource_attributes = {
              "process.cgroup".enabled = true;
              "process.parent_pid".enabled = false;
              "process.command".enabled = false;
              "process.command_line".enabled = false;
              "process.executable.path".enabled = false;
              "process.owner".enabled = false;
            };
            mute_process_exe_error = true;
            mute_process_user_error = true;
          };
          processes = { };
          system = { };
        };
      };

      # Tag metrics with hostname
      processors.attributes.actions = [
        {
          key = "host";
          value = config.networking.hostName;
          action = "insert";
        }
      ];

      exporters."otlp_http/victoriametrics" = {
        auth.authenticator = "basicauth/client";
        compression = "gzip";
        encoding = "proto";
        metrics_endpoint = "https://vm.monitoring.htz.nbg.infra.as62028.de/opentelemetry/v1/metrics";
      };

      service = {
        extensions = [ "basicauth/client" ];
        pipelines.metrics = {
          receivers = [ "host_metrics" ];
          processors = [ "attributes" ];
          exporters = [ "otlp_http/victoriametrics" ];
        };
      };
    };
  };
}
