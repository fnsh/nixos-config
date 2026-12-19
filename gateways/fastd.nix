{
  config,
  lib,
  pkgs,
  ...
}:
let
  meshCfg = config.services.meshGateway;
  domains = builtins.attrValues config.fnsh.sites.fnsh.domains;
  peersDir = "/var/lib/fastd-keys";

  fastd = pkgs.fastd.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      (pkgs.fetchpatch {
        url = "https://github.com/fnsh/fastd/compare/4616c4f1af12a4cda69d35edc5aff305f4bcd57f...9c7a43c98dcdb0c493a1f73c4cf7488787812d01.diff";
        hash = "sha256-+BvlxTKeR+mvwY+55E7RbqQkn0mvHH10ZGq2iWqseoo=";
      })
    ];
  });

  onboardingAddr = "fe80::f421:d:1";
  onboardingPort = 15837;
  monitoringAddr = "2a01:4f8:1c19:cfee::1";
  monitoringHost = "collector.monitoring.htz.nbg.infra.as62028.de";

  mkFastdConf =
    domain:
    pkgs.writeText "fastd-dom${toString domain.id}.conf" ''
      interface "fastd-dom${toString domain.id}-%k";
      bind any:${toString domain.fastdPort};

      method "null@l2tp";
      method "null";
      method "salsa2012+umac";

      offload l2tp yes;
      persist interface no;

      hide ip addresses yes;
      log level info;

      mode multitap;
      mtu 1312;
      include "${config.age.secrets."fastd_key_gw${toString meshCfg.gwId}".path}";

      include peers from "${peersDir}";

      peer group "onboarding" {
        interface "onb${toString domain.id}-%k";
        peer limit 50;
        on verify "true";
      }
    '';

  mkFastdService =
    domain:
    lib.nameValuePair "fastd-dom${toString domain.id}" {
      description = "fastd interface for domain ${toString domain.id}";
      after = [
        "network.target"
        "network-online.target"
        "fastd-key-update.service"
      ];
      wants = [
        "network-online.target"
        "fastd-key-update.service"
      ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        ExecStart = "${lib.getExe fastd} --config ${mkFastdConf domain}";
        ExecReload = "${pkgs.coreutils}/bin/kill -HUP $MAINPID";
        Restart = "on-failure";
        RestartSec = "5s";
        # Capabilities needed to create TUN/TAP interfaces.
        AmbientCapabilities = [
          "CAP_NET_ADMIN"
          "CAP_NET_RAW"
          "cap_net_bind_service"
        ];
        CapabilityBoundingSet = [
          "CAP_NET_ADMIN"
          "CAP_NET_RAW"
          "cap_net_bind_service"
        ];
        DynamicUser = true;
      };
    };
in
{
  config = {
    systemd.network.networks."46-fastd-onboarding" = {
      matchConfig.Name = "onb*-*";
      networkConfig = {
        Address = [ "${onboardingAddr}/64" ];
        LinkLocalAddressing = false;
        IPv6AcceptRA = false;
        DHCP = false;
      };
    };

    networking.firewall.interfaces."onb*".allowedTCPPorts = [ onboardingPort ];

    networking.nftables.tables."fastd-onboarding" = {
      family = "inet";
      content = ''
        chain forward {
          type filter hook forward priority filter - 10; policy accept;
          iifname "onb*" reject with icmpx type admin-prohibited
          oifname "onb*" drop
        }
      '';
    };

    age.secrets."fastd_key_gw${toString meshCfg.gwId}" = {
      file = ../secrets/fastd_key_gw${toString meshCfg.gwId}.age;
      mode = "666";
    };

    environment.systemPackages = [ fastd ];

    services.nginx.appendHttpConfig = ''
      limit_req_zone $server_port zone=fastd_onboarding:1m rate=30r/s;
    '';
    services.nginx.virtualHosts."fastd-onboarding" = {
      listen = [
        {
          addr = "[::]";
          port = onboardingPort;
        }
      ];
      locations."/".return = "404";
      locations."= /report" = {
        proxyPass = "https://[${monitoringAddr}]/fastd-onboarding/report";
        recommendedProxySettings = false;
        extraConfig = ''
          limit_except POST { deny all; }
          limit_req zone=fastd_onboarding burst=300;
          client_max_body_size 16k;
          proxy_set_header Host ${monitoringHost};
          proxy_ssl_server_name on;
          proxy_ssl_name ${monitoringHost};
          proxy_ssl_verify on;
          proxy_ssl_verify_depth 3;
          proxy_ssl_trusted_certificate /etc/ssl/certs/ca-certificates.crt;
        '';
      };
    };

    systemd.services = lib.listToAttrs (map mkFastdService domains);
    networking.firewall.interfaces.frontend.allowedUDPPorts = map (dom: dom.fastdPort) domains;

    networking.firewall.interfaces."fastd-*" = {
      allowedUDPPorts = [ 42453 ];
      allowedTCPPorts = [ onboardingPort ];
    };
    services.fastd-server-side-ratelimit = {
      enable = true;
      interfacePrefix = "fastd-dom";

      targetLimits = [
        {
          # default fallback (matches any target/subtarget not otherwise matched)
          target = "";
          # This is based on the assumption we have a VDSL100 Line-Rate
          initialDownstreamRate = 85000;
          initialUpstreamRate = 35000;
        }
        {
          target = "ath79";
          maxDownstreamRate = 40000;
          maxUpstreamRate = 10000;
        }
        {
          target = "ipq40xx";
          maxDownstreamRate = 70000;
          maxUpstreamRate = 20000;
        }
        {
          target = "lantiq";
          maxDownstreamRate = 7000;
          maxUpstreamRate = 2000;
        }
        {
          target = "ramips";
          maxDownstreamRate = 15000;
          maxUpstreamRate = 4000;
        }
        {
          target = "ramips";
          subtarget = "mt7621";
          maxDownstreamRate = 70000;
          maxUpstreamRate = 30000;
        }
      ];
    };
  };
}
