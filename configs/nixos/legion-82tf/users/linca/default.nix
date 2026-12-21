{ pkgs, funkcia-utils, ... }: {
  funkcia.os = {
    user.linca = {
      is-admin = true;
    };

    nocow = {
      target = "/home/linca/.local/nocow";

      entries = {
        "moe.sable.client@data".mode = "mount";
        "moe.sable.client@data".source = "/home/linca/.var/app/moe.sable.client/data";
        "moe.crychic@data".source = "/home/linca/.local/share/crychic.moe";
        "moe.crychic@cache".source = "/home/linca/.cache/crychic.moe";
        "com.tencent.qq@data".source = "/home/linca/.config/QQ";
      };
    };
  };

  users.users.linca = {
    shell = pkgs.fish;
    description = "Calorie Zero";
  };

  home-manager.users.linca = {
    imports = [
      (funkcia-utils.projectPath /configs/home/linca/home.nix)
      ./home.nix
    ];
    home.stateVersion = "26.05";
  };

  programs.localsend.enable = true;

  # 为什么安装在这里而不是 home manager
  # 因为这样才有 polkit policy
  environment.systemPackages = with pkgs; [
    bitwarden-desktop
    gparted
  ];

  # Bitwarden 设置页每秒轮询 biometrics 状态会反复新建 secret session，
  # 把 oo7-daemon 调到 warn，避免 INFO 日志刷屏
  systemd.user.services.oo7-daemon.serviceConfig.Environment = [ "RUST_LOG=warn" ];
}
