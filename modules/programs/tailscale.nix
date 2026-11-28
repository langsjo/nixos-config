{
  config,
  lib,
  ...
}:
let
  cfg = config.custom.tailscale;
in
{
  options.custom.tailscale = {
    ip = lib.mkOption {
      description = "this host's tailscale IPv4 address";
      type = with lib.types; nullOr str;
      default = null;
    };
  };

  config = {
    services.tailscale = {
      enable = true;
      openFirewall = true;
      extraUpFlags = [
        "--login-server=https://headscale.langsjo.dev"
      ];
    };

    # Linux accepts packets for any local address on any interface, so without this a LAN
    # host could route to the tailscale IP via this machine and reach services bound to it.
    # Inserted above nixos-fw's own loopback and port rules, so loopback is accepted here.
    networking.firewall.extraCommands = lib.mkIf (cfg.ip != null) ''
      iptables -w -I nixos-fw -d ${cfg.ip} ! -i tailscale0 -j nixos-fw-refuse
      iptables -w -I nixos-fw -d ${cfg.ip} -i lo -j nixos-fw-accept
    '';

    assertions = [
      {
        assertion = cfg.ip == null || !config.networking.nftables.enable;
        message = "custom.tailscale.ip: the tailscale IP firewall rule only supports the iptables firewall";
      }
    ];
  };
}
