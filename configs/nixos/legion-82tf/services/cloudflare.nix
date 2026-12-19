{ pkgs, ... }: {
  services.cloudflared.enable = true;
  services.cloudflare-warp.enable = true;

  # warp-svc 默认就以 DEBUG 级别往 stdout 打日志（且 journald 一律按 info 优先级
  # 收），又不读 RUST_LOG、没有日志级别选项。用 systemd 的日志过滤丢掉
  # DEBUG/INFO，保留 WARN/ERROR；warp-svc 输出带 ANSI 颜色码，先关掉才能匹配。
  systemd.services.cloudflare-warp.environment.NO_COLOR = "1";
  systemd.services.cloudflare-warp.serviceConfig.LogFilterPatterns = [
    "~^[0-9-]+T[0-9:.]+Z +(TRACE|DEBUG|INFO) "
  ];

  environment.systemPackages = with pkgs; [
    cloudflared
    cloudflare-warp
  ];
}
