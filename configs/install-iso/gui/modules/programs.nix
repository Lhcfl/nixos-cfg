{ lib, pkgs, ... }: {
  funkcia.os.presets.host.programs.enable = true;
  programs.ssh.startAgent = lib.mkForce false;

  programs = {
    fish.enable = true;
    nushell.enable = true;
    git.enable = true;
    nh.enable = true;
    neovim.enable = true;
    mtr.enable = true;
    nix-ld.enable = true;
  };

  # 需要的话在这里加 live 环境里的包 / 用户
  environment.systemPackages = with pkgs; [
    # gui helper
    alacritty
    qdiskinfo
    gparted
    kdePackages.partitionmanager
    # 添加 coding agent 方便调试
    pi-coding-agent
  ];
}
