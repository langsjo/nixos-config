{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.custom.pipebin;
  pipebin = inputs.pipebin.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  options.custom.pipebin = {
    enable = lib.mkEnableOption "hosting pipebin";
    domain = lib.mkOption {
      description = "pipebin domain";
      type = lib.types.str;
    };
    port = lib.mkOption {
      description = "pipebin port";
      type = lib.types.port;
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.pipebin = {
      description = "pipebin HTTP pipe relay";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      environment = {
        PIPEBIN_LISTEN = "127.0.0.1:${toString cfg.port}";
        PIPEBIN_BASE_URL = "https://${cfg.domain}";
        PIPEBIN_TRUSTED_PROXIES = "127.0.0.1";
      };
      serviceConfig = {
        ExecStart = lib.getExe pipebin;
        Restart = "on-failure";
        # Transfers live in RAM only, so the service needs no state or writable paths.
        DynamicUser = true;
        UMask = "0077";
        CapabilityBoundingSet = "";
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        PrivateUsers = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectProc = "invisible";
        ProcSubset = "pid";
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        RemoveIPC = true;
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
        ];
        # Only nginx on loopback talks to pipebin.
        IPAddressAllow = "localhost";
        IPAddressDeny = "any";
        SystemCallArchitectures = "native";
        SystemCallFilter = [
          "@system-service"
          "~@privileged"
          "~@resources"
        ];
      };
    };

    services.nginx.virtualHosts.${cfg.domain} = {
      forceSSL = true;
      enableACME = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString cfg.port}";
        # From pipebin's README: uploads must stream to pipebin over HTTP/2, and
        # the timeouts must cover its wait TTL and idle timeout (10 min each).
        # Paths carry chosen names, passwords and upload tokens, so no access log.
        extraConfig = ''
          proxy_http_version 2;
          proxy_request_buffering off;
          proxy_buffering off;
          client_max_body_size 0;
          proxy_read_timeout 1h;
          proxy_send_timeout 1h;
          client_body_timeout 1h;
          access_log off;
        '';
      };
    };

    custom.dyndns.domains = [ cfg.domain ];
  };
}
