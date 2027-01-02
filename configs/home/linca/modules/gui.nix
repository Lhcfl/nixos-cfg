{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.funkcia.hm.gui;
in
{
  config = lib.mkIf cfg.enable {
    linca.agents.enable = true;

    funkcia.hm.gui.components.gnome.enable = true;
    home.sessionVariables = {
      # fix ngl 渲染器会在分数缩放的时候产生锯齿
      GSK_RENDERER = "vulkan";
    };

    home.pointerCursor = {
      name = "Bibata-Modern-Ice";
      package = pkgs.bibata-cursors;
    };

    services.wl-clip-persist.enable = true;

    home.packages = with pkgs; [
      telegram-desktop
      gradia # 截图和编辑工具
      funkcia.show-tray-items
      funkcia.chromium-markdown-reader
      funkcia.clipboard-compress
      funkcia.gui-screenrec
      qq
      wl-screenrec
    ];

    funkcia.hm.gui = {
      zen-browser.enable = true;
      zen-browser.isDefaultBrowser = true;

      # v2rayn.enable = true;
    };

    programs = {
      zed-editor.enable = true;

      vscode.enable = true;

      chromium.enable = true;

      google-chrome.enable = true;

      obsidian.enable = true;

      firefox.enable = true;
    };

    programs.thunderbird.enable = true;
    funkcia.hm.xdg.mime.defaultApplications.mailFormats = [ "thunderbird.desktop" ];
    funkcia.hm.xdg.mime.defaultApplications.markdownFormats = [ "chromium-markdown-reader.desktop" ];

    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
    };

  };
}
