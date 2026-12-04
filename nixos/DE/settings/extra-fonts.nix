{
  this,
  pkgs,
  lib,
  ...
}:
{
  this.options.enable = lib.mkEnableOption "额外的字体";

  config = lib.mkIf this.config.enable {
    fonts = {
      # when set to true, causes some "basic" fonts to be installed for reasonable
      # Unicode coverage. Set to true if you are unsure about what languages
      # you might end up reading.
      enableDefaultPackages = true;

      # create a directory with links to all fonts in /run/current-system/sw/share/X11/fonts.
      fontDir.enable = true;

      packages = with pkgs; [
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-cjk-serif
        noto-fonts-color-emoji
        source-han-sans
        source-han-serif
        source-serif
        source-serif-pro
        nunito # Google 字体，圆润的无衬线体

        # 衬线字体（类纸阅读 / PDF / 电子书）
        literata # Google Play Books 的阅读字体，电子书正文长读首选
        charis # 基于 Bitstream Charter，小字号/低分辨率下依然清晰
        eb-garamond # Garamond 复刻，纸张感最强，适合大字号的纯阅读
        libertinus # Linux Libertine 后继，学术正文与数学符号覆盖好

        # 界面字体（现代无衬线，UI 观感优先）
        inter # Rasmus Andersson 设计，Figma / GitHub 等大量 UI 在用
        inter-nerdfont # 带 Nerd Fonts 图标补丁的 Inter
        geist-font # Vercel 的 Geist Sans / Geist Mono
        figtree # 几何风格，字重齐全
        work-sans # 偏人文的 grotesque，正文可读性好

        # 中文字体（屏幕阅读）
        lxgw-neoxihei # 霞鹜新晰黑，思源黑体的屏幕优化版，小字号下更清爽
        i-dot-ming # 一点明体，为屏幕阅读设计的明体，字重齐全

        # 代码字体
        nerd-fonts.liberation
        maple-mono.NF-CN-unhinted
        lxgw-wenkai-screen
        lxgw-wenkai

        # 兼容字体
        hanazono # 花园明朝，覆盖了几乎所有的汉字

        # 与 Windows 对齐的核心西文/中文/等宽字体（均为 unfree 或微软开源授权）
        corefonts # Arial / Times New Roman / Courier New / Verdana / Georgia / Impact / Webdings
        vista-fonts # Calibri / Cambria / Candara / Consolas / Constantia / Corbel
        vista-fonts-chs # 微软雅黑
        cascadia-code # 微软开源等宽字体，Windows Terminal 同款
      ];

      fontconfig.enable = true;
      fontconfig.defaultFonts = {
        # Sans serif fonts: prefer Western fonts, then CJK variants
        sansSerif = [
          "Noto Sans"
          "Noto Sans CJK SC"
          "Noto Sans CJK TC"
          "Noto Sans CJK JP"
          "Noto Sans CJK KR"
          "Noto Color Emoji"
        ];

        # Serif fonts: prefer Western fonts, then CJK variants
        serif = [
          "Noto Serif"
          "Noto Serif CJK SC"
          "Noto Serif CJK TC"
          "Noto Serif CJK JP"
          "Noto Serif CJK KR"
          "Noto Color Emoji"
        ];

        # Monospace fonts: Maple Mono for programming, fallback to Noto Sans Mono
        monospace = [
          "Maple Mono NF CN"
          "Noto Sans Mono"
          "Noto Color Emoji"
        ];

        # Emoji font
        emoji = [
          "Noto Color Emoji"
        ];
      };
    };

    programs.steam.fontPackages = with pkgs; [
      noto-fonts
      noto-fonts-cjk-sans
    ];
  };
}
