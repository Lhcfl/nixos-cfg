# fixes/nixpkgs-build-regressions.nix
#
# =============================================================================
#  nixpkgs 2026-12 更新后的构建回归修复
# =============================================================================
#
# 背景：把 flake.lock 更新到 nixpkgs cdaea04 后，legion-82tf 构建出现 4 个
# 根因失败（devenv 已单独注释掉，gnustep-base 因不再安装 unar 而不再需要）。
# 这里用 overlay 修掉剩余在 nixpkgs 打包层的回归：
#
#   1. lenovo-legion-app   → pythonMetadataCheck 失败
#   2. qq                  → nettle 4.0 soname 变化（连带 home-manager 等失败）
#
# 注：QQ 的 wrapper（fixes/qq-crash-fixes.nix）用 `lib.mkAfter` 排在其它
# overlay 之后，所以这里的 qq nettle_3 修复会先生效，wrapper 包住的是修复版 qq。
#
# =============================================================================

{ ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      # ── 1. lenovo-legion-app ─────────────────────────────────────────────
      # 源码 setup.cfg 里的项目名是 legion_linux，而 derivation 的 pname 是
      # lenovo-legion-app。新版 pythonMetadataCheckHook 用 pname 去查
      # importlib.metadata，查不到就报 "No package metadata was found"。
      # 包名本身是上游有意的（mainProgram = legion_gui），跳过检查即可。
      lenovo-legion = prev.lenovo-legion.overrideAttrs (_: {
        dontCheckPythonMetadata = true;
      });

      # ── 2. qq ─────────────────────────────────────────────────────────────
      # QQ 3.2.35 自带的 /opt/QQ/resources/app/avsdk/librtmp.so 仍动态链接
      # libhogweed.so.6 / libnettle.so.8（nettle 3.x 的 soname）。新版 nixpkgs 把默认
      # nettle 升到 4.0，soname 变为 libhogweed.so.7 / libnettle.so.9，auto-patchelf
      # 在构建输入里找不到旧的 soname 而失败。给 qq 本体补上 nettle_3（3.10.2）的
      # 库搜索路径即可。
      qq = prev.qq.overrideAttrs (old: {
        buildInputs = (old.buildInputs or [ ]) ++ [ prev.nettle_3 ];
      });
    })
  ];
}
