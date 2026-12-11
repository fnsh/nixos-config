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

      mode multitap;
      mtu 1312;
      include "${config.age.secrets."fastd_key_gw${toString meshCfg.gwId}".path}";

      include peers from "${peersDir}";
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
        ExecStart = "${lib.getExe pkgs.fastd} --config ${mkFastdConf domain}";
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
    age.secrets."fastd_key_gw${toString meshCfg.gwId}" = {
      file = ../secrets/fastd_key_gw${toString meshCfg.gwId}.age;
      mode = "666";
    };

    environment.systemPackages = [ pkgs.fastd ];

    systemd.services = lib.listToAttrs (map mkFastdService domains);
    networking.firewall.interfaces.frontend.allowedUDPPorts = map (dom: dom.fastdPort) domains;

    networking.firewall.interfaces."fastd-*".allowedUDPPorts = [ 42453 ];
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
