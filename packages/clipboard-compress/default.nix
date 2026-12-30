{ ... }:
let
  name = "clipboard-compress";
in
{
  perSystem = { pkgs, config, ... }: {
    packages.${name} = pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = with pkgs; [
        bun
        wl-clipboard
        libwebp
        file
        libnotify
      ];
      text = ''
        exec bun ${./src/clipboard-compress.mjs} "$@"
      '';
      meta = {
        description = "压缩剪贴板图像为 WebP 并复制回剪贴板（--stdin 可配合区域截图）";
      };
    };

    overlayAttrs.${name} = config.packages.${name};
  };
}
