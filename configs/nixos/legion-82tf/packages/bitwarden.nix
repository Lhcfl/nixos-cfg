{ pkgs, ... }: {
  # 为什么安装在这里而不是 home manager
  # 因为这样才有 polkit policy
  environment.systemPackages = with pkgs; [
    bitwarden-desktop
  ];

  # Bitwarden 设置页每秒轮询 biometrics 状态会反复新建 secret session，
  # 把 oo7-daemon 调到 warn，避免 INFO 日志刷屏
  systemd.user.services.oo7-daemon.serviceConfig.Environment = [
    "RUST_LOG=warn"
  ];
}
