{
  pkgs,
  lib,
  config,
  ...
}:
let
  domainIds = lib.concatMapStringsSep " " (domain: toString domain.id) (
    builtins.attrValues config.fnsh.sites.fnsh.domains
  );
  fastdServices = lib.concatMapStringsSep " " (domain: "fastd-dom${toString domain.id}.service") (
    builtins.attrValues config.fnsh.sites.fnsh.domains
  );
in
{
  systemd.timers.fastd-key-update = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnUnitActiveSec = "5min";
      Unit = "fastd-key-update.service";
    };
  };
  systemd.services.fastd-key-update = {
    # Cannot use DynamicUser because we need to run systemctl
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = [
        "fastd-keys"
        "fastd-keys-domains"
      ];
    };
    after = [
      "network.target"
      "network-online.target"
    ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];

    path = [
      pkgs.git
      pkgs.findutils
      pkgs.gnused
      pkgs.systemdMinimal
    ];
    script = ''
      set -euf

      keys_dir="/var/lib/fastd-keys"
      peers_dir="/var/lib/fastd-keys-domains"
      target_repo="https://github.com/fnsh/fastd-keys.git"
      domains="${domainIds}"

      cd "$keys_dir"

      if [ ! -d ".git" ]; then
        git clone "$target_repo" .
      else
        echo "Updating fastd keys"
        git pull --quiet
      fi

      stamp="$(git rev-parse HEAD) $domains"
      if [[ "$(cat "$peers_dir/.stamp" 2>/dev/null || echo)" == "$stamp" ]]; then
        echo "No update found. Exiting"
        exit 0
      fi

      for dom in $domains; do
        dir="$peers_dir/dom$dom"
        rm -rf "$dir"
        mkdir "$dir"
        find "$keys_dir" -maxdepth 1 -type f ! -name '.*' -exec cp -t "$dir" {} +
        find "$dir" -type f -exec sed -i -e "\$a interface \"fastd-dom$dom-%k\";" {} +
      done
      echo "$stamp" > "$peers_dir/.stamp"

      echo "Reloading fastd services"
      # Issue reload, but do not block because on boot it would lead to this
      # unit blocking on a transaction waiting for itself
      systemctl --no-block try-reload-or-restart ${fastdServices} 
    '';
  };
}
