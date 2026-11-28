{
  config,
  ...
}:
{
  services = {
    openssh = {
      enable = true;
      ports = [ ];
      openFirewall = false;
      listenAddresses = [
        {
          addr = config.custom.tailscale.ip;
          port = 22;
        }
      ];

      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
        AllowUsers = [ config.custom.user.username ];
      };
    };
    fail2ban.enable = true;
  };

  systemd.services.sshd = {
    wants = [
      "network-online.target"
      "tailscaled.service"
    ];
    after = [
      "network-online.target"
      "tailscaled.service"
    ];
    unitConfig = {
      StartLimitIntervalSec = "0s";
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = "5s";
      RestartMaxDelaySec = "5min";
      RestartSteps = 10;
    };
  };

  users.users.${config.custom.user.username} = {
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEttEBVPGpr80Hj0QJ7DiQVQw8SyO7rFW0AE0KYaZcfo langsjo"
    ];
  };
}
