{ pkgs, ... }: {
  services.cloudflared.enable = true;
  services.cloudflare-warp.enable = true;

  environment.systemPackages = with pkgs; [
    cloudflared
    cloudflare-warp
  ];
}
