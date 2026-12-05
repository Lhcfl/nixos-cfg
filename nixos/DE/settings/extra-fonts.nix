{
  this,
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
{
  this.options.enable = lib.mkEnableOption "额外的字体";

  config = lib.mkIf this.config.enable (
    lib.mkMerge [
      # 通用字体
      {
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

            # 代码字体
            nerd-fonts.liberation
            maple-mono.NF-CN-unhinted
            lxgw-wenkai-screen
            lxgw-wenkai

            # 与 Windows 对齐的核心西文/中文/等宽字体（均为 unfree 或微软开源授权）
            corefonts # Arial / Times New Roman / Courier New / Verdana / Georgia / Impact / Webdings
            vista-fonts # Calibri / Cambria / Candara / Consolas / Constantia / Corbel
            vista-fonts-chs # 微软雅黑
            cascadia-code # 微软开源等宽字体，Windows Terminal 同款
          ];
        };

        fonts.fontconfig.enable = true;

        fonts.fontconfig.defaultFonts = {
          serif = [ "Noto Serif" ];
          sansSerif = [ "Noto Sans" ];
          monospace = [ "Maple Mono NF CN" ];
          emoji = [ "Noto Color Emoji" ];
        };

        programs.steam.fontPackages = with pkgs; [
          noto-fonts
          noto-fonts-cjk-sans
        ];
      }

      # 用于衬线字体
      {
        fonts.packages = with pkgs; [
          # 衬线字体（类纸阅读 / PDF / 电子书）
          source-serif
          source-serif-pro
          literata # Google Play Books 的阅读字体，电子书正文长读首选
          charis # 基于 Bitstream Charter，小字号/低分辨率下依然清晰
          eb-garamond # Garamond 复刻，纸张感最强，适合大字号的纯阅读
          libertinus # Linux Libertine 后继，学术正文与数学符号覆盖好
        ];

        fonts.fontconfig.defaultFonts.serif = lib.mkBefore [ "Source Serif 4" ];
      }

      # sans serif
      {
        fonts.packages = with pkgs; [
          # 界面字体（现代无衬线，UI 观感优先）
          inter # Rasmus Andersson 设计，Figma / GitHub 等大量 UI 在用
          inter-nerdfont # 带 Nerd Fonts 图标补丁的 Inter
          geist-font # Vercel 的 Geist Sans / Geist Mono
          figtree # 几何风格，字重齐全
          work-sans # 偏人文的 grotesque，正文可读性好
          nunito # Google 字体，圆润的无衬线体
          open-sans
          ubuntu-sans
        ];

        fonts.fontconfig.defaultFonts.sansSerif = lib.mkBefore [ "Open Sans" ];
      }

      # CN fonts
      {
        fonts.packages = with pkgs; [
          # 思源系列
          source-han-sans
          source-han-serif
          lxgw-neoxihei # 霞鹜新晰黑，思源黑体的屏幕优化版，小字号下更清爽
          nur.repos.linyinfeng.lxgw-neozhisong # 霞鹜新致宋，来自 NUR
          inputs.lhcfl-nur.packages.${pkgs.stdenv.hostPlatform.system}.ximosong # 戏墨宋 SC，来自 Lhcfl/nur-packages
          i-dot-ming # 一点明体，为屏幕阅读设计的明体，字重齐全
          # 兼容字体
          hanazono # 花园明朝，覆盖了几乎所有的汉字
          arphic-uming # 文鼎 PL 上海宋（AR PL UMing，明体）
          arphic-ukai # 文鼎 PL 中楷（AR PL UKai，楷体）
        ];

        # 按 lang 改写 CJK 地区字形的规则，作为片段交给 funkcia.os.fonts.conf，
        # 外壳（<?xml?> / <fontconfig>）由 nixos/fonts.nix 统一补上。
        funkcia.os.fonts.conf =
          let
            buildPattern =
              tester: family:
              let
                teststmt =
                  if tester != "" then
                    ''<test name="lang" compare="contains"><string>${tester}</string></test>''
                  else
                    "";

                xmlString = x: "<string>${x}</string>";
              in
              ''
                <match target="pattern">
                  ${teststmt}
                  <test name="family"><string>sans-serif</string></test>
                  <edit name="family" mode="append" binding="same">
                    ${xmlString "Noto Sans CJK ${family}"}
                  </edit>
                </match>
                <match target="pattern">
                  ${teststmt}
                  <test name="family"><string>serif</string></test>
                  <edit name="family" mode="append" binding="same">
                    ${xmlString "Noto Serif CJK ${family}"}
                  </edit>
                </match>
              '';
          in
          lib.concatMapAttrsStringSep "\n\n" buildPattern {
            "zh-cn" = "SC";
            "zh-tw" = "TC";
            "zh-hk" = "HK";
            "ja" = "JP";
            "ko" = "KR";
          }
          + ''
            <!-- 没有 lang 命中时的兜底：prepend 到 sans-serif/serif 占位族之前，
                 这样排在 65-nonlatin.conf 追加的 MS Gothic / MS Mincho 之前；
                 52 prepend 的拉丁字体仍在最前面，拉丁显示不受影响 -->
            <match target="pattern">
              <test name="family"><string>sans-serif</string></test>
              <edit name="family" mode="prepend" binding="weak"><string>Noto Sans CJK SC</string></edit>
            </match>
            <match target="pattern">
              <test name="family"><string>serif</string></test>
              <edit name="family" mode="prepend" binding="weak"><string>Noto Serif CJK SC</string></edit>
            </match>
          '';
      }

    ]
  );
}
