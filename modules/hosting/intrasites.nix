{
  config,
  lib,
  ...
}:
let
  cfg = config.custom.intrasites;
in
{
  options.custom.intrasites = {
    enable = lib.mkEnableOption "using caddy to serve intra websites";
    bindIP = lib.mkOption {
      description = "the IP address to bind caddy to";
      type = lib.types.str;
      default = config.custom.tailscale.ip;
      defaultText = lib.literalExpression "config.custom.tailscale.ip";
    };
    sites = lib.mkOption {
      description = "services to only host internally behind tailscale via caddy";
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            port = lib.mkOption {
              description = "the local port the service listens on";
              type = lib.types.port;
            };
            listenPorts = lib.mkOption {
              description = ''
                ports caddy serves the site on. 443 also redirects http on port 80 to https,
                any other port only accepts https.
              '';
              type = with lib.types; nonEmptyListOf port;
              default = [ 443 ];
            };
          };
        }
      );
      default = { };
    };
  };
  config = lib.mkIf cfg.enable {
    # caddy only fails at startup on an https address on port 80
    assertions = lib.mapAttrsToList (domain: site: {
      assertion = !(lib.elem 80 site.listenPorts);
      message = "custom.intrasites.sites.${domain}.listenPorts: port 80 can't serve TLS, 443 already redirects it";
    }) cfg.sites;

    services.caddy = {
      enable = true;
      globalConfig = ''
        default_bind ${cfg.bindIP}
        auto_https disable_certs
      '';
      virtualHosts = lib.mapAttrs (
        domain: site:
        let
          addresses = map (
            port: if port == 443 then domain else "https://${domain}:${toString port}"
          ) site.listenPorts;
        in
        {
          hostName = lib.head addresses;
          serverAliases = lib.tail addresses;
          logFormat = ''
            output file ${config.services.caddy.logDir}/access-${domain}.log
          '';
          extraConfig = ''
            reverse_proxy 127.0.0.1:${toString site.port}
          '';
          useACMEHost = domain;
        }
      ) cfg.sites;
    };

    custom.certs = {
      enable = true;
      dns01Domains = lib.mapAttrs (domain: _: {
        group = "caddy";
      }) cfg.sites;
    };

    # allow restarting in case tailscale is not yet up to bind to ip
    systemd.services.caddy = {
      unitConfig = {
        StartLimitIntervalSec = lib.mkForce "0s";
      };
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "5s";
        RestartMaxDelaySec = "5min";
        RestartSteps = 10;
        RestartPreventExitStatus = lib.mkForce "";
      };
    };
  };
}
