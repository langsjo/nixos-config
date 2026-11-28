{
  lib,
  config,
  ...
}:
let
  cfg = config.custom.arr.qbittorrent;
in
{
  options.custom.arr.qbittorrent = {
    webUIPort = lib.mkOption {
      description = "qbittorrent webui port";
      type = lib.types.port;
    };
    webUIDomain = lib.mkOption {
      description = "domain for webui";
      type = lib.types.str;
    };
    caddyPorts = lib.mkOption {
      description = "ports caddy serves the webui on";
      type = with lib.types; nonEmptyListOf port;
      default = [ 443 ];
    };
    torrentPort = lib.mkOption {
      description = "qbittorrent torrenting port";
      type = lib.types.port;
    };
  };

  config = lib.mkIf config.custom.arr.enable {

    systemd.tmpfiles.rules = [
      "d /srv/torrents 2750 ${config.services.qbittorrent.user} media -"
    ];
    custom.user.extraGroups = [ config.services.qbittorrent.group ];

    services.qbittorrent = {
      enable = true;
      webuiPort = cfg.webUIPort;
      torrentingPort = cfg.torrentPort;
      openFirewall = false;
    };
    custom.arr.wireguard = {
      allowedTCPPorts = [ cfg.torrentPort ];
      allowedUDPPorts = [ cfg.torrentPort ];
    };

    # fix problems with system clock resetting
    systemd.additionalUpstreamSystemUnits = [ "systemd-time-wait-sync.service" ];
    systemd.services.qbittorrent = lib.mkMerge [
      config.custom.arr.wireguard.netnsConfig
      {
        wants = [ "time-sync.target" ];
        after = [ "time-sync.target" ];
        serviceConfig.UMask = "0002"; # allow group to write
      }
    ];

    custom.intrasites.sites.${cfg.webUIDomain} = {
      port = cfg.webUIPort;
      listenPorts = cfg.caddyPorts;
    };
    custom.arr.wireguard.netnsProxies."qbittorrent" = cfg.webUIPort;
  };
}
