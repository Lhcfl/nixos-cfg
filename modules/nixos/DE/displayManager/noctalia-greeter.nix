{
  this,
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = this.config;
  greeterUser = config.services.greetd.settings.default_session.user;
in
{
  this.options = {
    enable = lib.mkEnableOption "noctalia-greeter module, which is a TUI login manager (or display manager).";
  };

  config = lib.mkIf cfg.enable {
    services.accounts-daemon.enable = true;

    services.displayManager.noctalia-greeter = {
      enable = true;
      cursorTheme.name = "Bibata-Modern-Ice";
      cursorTheme.package = pkgs.bibata-cursors;
    };

    security.pam.services.noctalia-greeter = {
      enableGnomeKeyring = lib.mkIf config.services.gnome.gnome-keyring.enable true;
    };

    # noctalia-greeter 通过 AccountsService 的 IconFile 取头像，而 AccountsService
    # 在用户没有显式设置 Icon 时，IconFile 恒为 $HOME/.face（见 accountsservice
    # src/user.c: user_reset_icon_file()）。greeter 以独立用户身份运行，若
    # $HOME 是 0700 则无法穿越目录读到 .face，只能显示占位头像。
    #
    # 这里为所有配置了 funkcia.hm.avatar 的用户给 greeter 加 ACL：只给 x（穿越
    # 权限，不授予列目录）。.face 本身是 home-manager 指向 /nix/store 的全局可读
    # 文件，所以只差 home 目录这一段穿越权限。
    systemd.tmpfiles.settings.noctalia-greeter = lib.pipe config.home-manager.users [
      (lib.attrsets.filterAttrs (name: value: value.funkcia.hm.avatar != null))
      (lib.attrsets.mapAttrs' (
        name: user: {
          name = user.home.homeDirectory;
          value."a+" = {
            argument = "u:${greeterUser}:x";
          };
        }
      ))
    ];
  };
}
