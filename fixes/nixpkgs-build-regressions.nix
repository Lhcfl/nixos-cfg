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
    })
  ];
}
