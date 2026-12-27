# fixes/firefox-codecs.nix
#
# 把 zen-browser-flake 的 Zen Browser 以 `pkgs.zen-browser` 暴露出来，并附加
# VA-API / 硬件解码偏好。
#
# zen-browser-flake 只提供 flake outputs，没有 overlay，而 home-manager 里
# 直接引用 `pkgs.zen-browser`，所以这里补一个 overlay。
#
# 上游现在已自行处理 FFmpeg 接线（passthru.withFFmpeg = true），并用真实的
# Firefox 基础版本选择匹配的 FFmpeg 主版本（libavcodec soname），因此这里不再
# 覆盖 version 或改写 passthru。

{ inputs, ... }:
{
  nixpkgs.overlays = [
    (
      final: prev:
      let
        inherit (final.stdenv.hostPlatform) system;

        unwrapped = inputs.zen-browser.packages.${system}.zen-browser-unwrapped;

        # wrapFirefox picks the FFmpeg major from browser.version, so present
        # the Firefox base version while keeping Zen's own version in the name.
        browserForWrapper = unwrapped // {
          version = unwrapped.firefoxVersion;
        };
      in
      {
        zen-browser = final.wrapFirefox browserForWrapper {
          pname = "zen-browser";
          inherit (unwrapped) version;
          extraPrefs = ''
            pref("media.ffmpeg.vaapi.enabled", true);
            pref("media.hardware-video-decoding.enabled", true);
            pref("media.hardware-video-decoding.force-enabled", true);
            pref("media.hardware-video-decoding.failures", 0);
            pref("gfx.webrender.all", true);
          '';
        };
      }
    )
  ];
}
