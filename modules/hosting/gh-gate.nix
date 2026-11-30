{
  config,
  inputs,
  lib,
  ...
}:
let
  cfg = config.custom.gh-gate;
in
{
  imports = [
    inputs.gh-gate.nixosModules.server
  ];

  options.custom.gh-gate = {
    enable = lib.mkEnableOption "hosting gh-gate";
    domain = lib.mkOption {
      description = "gh-gate domain";
      type = lib.types.str;
    };
    uiPort = lib.mkOption {
      description = "local port for the gh-gate approval UI";
      type = lib.types.port;
    };
    apiPort = lib.mkOption {
      description = "local port for the gh-gate agent API";
      type = lib.types.port;
    };
    uiCaddyPorts = lib.mkOption {
      description = "ports caddy serves the gh-gate approval UI on";
      type = with lib.types; nonEmptyListOf port;
      default = [ 443 ];
    };
    apiCaddyPorts = lib.mkOption {
      description = "ports caddy serves the gh-gate agent API on";
      type = with lib.types; nonEmptyListOf port;
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets = lib.genAttrs [ "gh-gate-token" "gh-gate-password-hash" ] (_: {
      sopsFile = ../secrets/gorilla/gh-gate.yaml;
    });

    services.gh-gate = {
      enable = true;
      uiListen = "127.0.0.1:${toString cfg.uiPort}";
      apiListen = "127.0.0.1:${toString cfg.apiPort}";
      trustedProxies = [ "127.0.0.1" ];
      tokenFile = config.sops.secrets."gh-gate-token".path;
      uiPasswordHashFile = config.sops.secrets."gh-gate-password-hash".path;
      uiUser = "langsjo";
      commitName = "langsjo";
      commitEmail = "roylangsjo@gmail.com";
      tailscale.enable = true;
    };

    custom.intrasites.sites = {
      "${cfg.domain}-ui" = {
        inherit (cfg) domain;
        port = cfg.uiPort;
        listenPorts = cfg.uiCaddyPorts;
      };
      "${cfg.domain}-api" = {
        inherit (cfg) domain;
        port = cfg.apiPort;
        listenPorts = cfg.apiCaddyPorts;
      };
    };
  };
}
