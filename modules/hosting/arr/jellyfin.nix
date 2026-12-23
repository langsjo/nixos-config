{
  config,
  lib,
  ...
}:
let
  cfg = config.custom.arr.jellyfin;
in
{
  options.custom.arr.jellyfin = {
    port = lib.mkOption {
      description = "jellyfin port";
      type = lib.types.port;
    };
    domain = lib.mkOption {
      description = "jellyfin domain";
      type = lib.types.str;
    };
    caddyPorts = lib.mkOption {
      description = "ports caddy serves jellyfin on";
      type = with lib.types; nonEmptyListOf port;
      default = [ 443 ];
    };
    public = {
      enable = lib.mkEnableOption "exposing jellyfin on the public internet via nginx";
      domain = lib.mkOption {
        description = "public jellyfin domain";
        type = lib.types.str;
      };
    };
    hwAccDev = lib.mkOption {
      description = "device for hardware acceleration";
      type = lib.types.str;
    };
  };

  config = lib.mkIf config.custom.arr.enable (
    lib.mkMerge [
      {
        hardware.graphics.enable = true;
        services = {
          jellyfin = {
            enable = true;
            openFirewall = false;
            hardwareAcceleration = {
              enable = true;
              device = cfg.hwAccDev;
              type = "vaapi";
            };
          };
        };
        systemd.services.jellyfin = config.custom.arr.wireguard.netnsConfig;
        custom.arr.wireguard.netnsProxies."jellyfin" = cfg.port;
        custom.intrasites.sites.${cfg.domain} = {
          inherit (cfg) port;
          listenPorts = cfg.caddyPorts;
        };
      }
      (lib.mkIf cfg.public.enable {
        custom.dyndns.domains = [ cfg.public.domain ];
        services.nginx = {
          enable = true;
          virtualHosts.${cfg.public.domain} = {
            forceSSL = true;
            enableACME = true;
            extraConfig = ''
              client_max_body_size 20M;
            '';
            locations."/" = {
              proxyPass = "http://127.0.0.1:${toString cfg.port}";
              proxyWebsockets = true;
              extraConfig = ''
                proxy_buffering off;
              '';
            };
          };
        };
      })
    ]
  );
}
