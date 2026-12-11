{
  imports = [
    ./adguardhome.nix
    ./arr
    ./attic.nix
    ./cliproxyapi.nix
    ./certs.nix
    ./dyndns.nix
    ./gh-gate.nix
    ./headscale.nix
    ./resticserver.nix
    ./intrasites.nix
    ./pipebin.nix
  ];

  services.nginx = {
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedBrotliSettings = true;
    recommendedUwsgiSettings = true;
  };
}
