{
  this,
  lib,
  pkgs,
  ...
}:
{
  this.options.enable = lib.mkEnableOption ''
    tools for images and videos
  '';

  config = lib.mkIf this.config.enable {
    environment.systemPackages = with pkgs; [
      libwebp # cwebp / dwebp / gif2webp 等图片转换工具
      imagemagick
      ffmpeg
      lottieconverter # 转换 tgs
    ];
  };
}
