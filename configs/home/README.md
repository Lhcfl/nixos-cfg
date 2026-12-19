---
description: Home Manager 用户配置与 standalone 实例
---

# Home Manager Configurations

## 路径约定

- 用户共享配置放在 `<username>/` 下，例如 [`linca/`](linca/)，入口为 `home.nix`
- standalone Home Manager 实例放在 `<username>@<id>/` 下，例如
  `linca@debian-82tf/`、`linca@wsl/`，入口为 `home.nix`，由
  `configs/parts/home.nix` 的 `home.instances` 注册
- 共享 Home Manager 模块放在 `modules/home/`
