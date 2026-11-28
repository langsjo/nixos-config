{
  config,
  lib,
  ...
}:
let
  cfg = config.custom.intrasites;
  # one entry per (domain, port) caddy serves, to detect two sites claiming the same one
  servedAddresses = lib.concatLists (
    lib.mapAttrsToList (
      name: site: map (port: "${site.domain}:${toString port}") site.listenPorts
    ) cfg.sites
  );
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
      description = ''
        services to only host internally behind tailscale via caddy. Several sites can share a
        domain if they listen on different ports.
      '';
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, ... }:
          {
            options = {
              domain = lib.mkOption {
                description = "the domain the site is served on";
                type = lib.types.str;
                default = name;
              };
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
        )
      );
      default = { };
    };
  };
  config = lib.mkIf cfg.enable {
    # caddy only fails at startup on an https address on port 80
    assertions =
      lib.mapAttrsToList (name: site: {
        assertion = !(lib.elem 80 site.listenPorts);
        message = "custom.intrasites.sites.${name}.listenPorts: port 80 can't serve TLS, 443 already redirects it";
      }) cfg.sites
      ++ [
        {
          assertion = lib.allUnique servedAddresses;
          message = "custom.intrasites.sites: a domain and port pair is served by more than one site";
        }
      ];

    services.caddy = {
      enable = true;
      globalConfig = ''
        default_bind ${cfg.bindIP}
        auto_https disable_certs
      '';
      virtualHosts = lib.mapAttrs (
        name: site:
        let
          addresses = map (
            port: if port == 443 then site.domain else "https://${site.domain}:${toString port}"
          ) site.listenPorts;
        in
        {
          hostName = lib.head addresses;
          serverAliases = lib.tail addresses;
          logFormat = ''
            output file ${config.services.caddy.logDir}/access-${name}.log
          '';
          extraConfig = ''
            reverse_proxy 127.0.0.1:${toString site.port}
          '';
          useACMEHost = site.domain;
        }
      ) cfg.sites;
    };

    custom.certs = {
      enable = true;
      dns01Domains = lib.mapAttrs' (
        _: site: lib.nameValuePair site.domain { group = "caddy"; }
      ) cfg.sites;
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
