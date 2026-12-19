# NixOS Configurations

存放各种 NixOS / Home Manager 配置文件的仓库。

[🔍️ Search Options](https://lhcfl.github.io/nixos-cfg)
[📖️ Options Documentation](docs.md)

## 路径约定

<!-- dprint-ignore-start -->
<!-- BEGIN_GEN_README_TREE -->

|  # |                          path                          |                                  description                                  |
|----|--------------------------------------------------------|-------------------------------------------------------------------------------|
|  0 | [`configs/home/`](configs/home/)                       | Home Manager 用户配置与 standalone 实例                                       |
|  1 | [`configs/home/linca/`](configs/home/linca/)           | Linca 的用户配置                                                              |
|  2 | [`configs/home/linca/sync/`](configs/home/linca/sync/) | 这里的文件直接被软链接到对应文件夹，从而方便无需 switch 随时更改。            |
|  3 | [`configs/nixos/`](configs/nixos/)                     | 存放各主机（hostname）的 NixOS 配置                                           |
|  4 | [`fixes/`](fixes/)                                     | 存放对所有设备、用户生效的“修复”。一般存放上游包有错误的时候，`overrideAttrs` |
|  5 | [`modules/home/`](modules/home/)                       | 对所有用户生效的 Home Manager 模块                                            |
|  6 | [`modules/nixos/DE/`](modules/nixos/DE/)               | **D**esktop **E**nvironment Configurations                                    |
|  7 | [`modules/nixos/`](modules/nixos/)                     | 所有设备都可复用的 NixOS 模块与预设                                           |
|  8 | [`modules/parts/`](modules/parts/)                     | flake-parts 模块                                                              |
|  9 | [`packages/`](packages/)                               | 存放一些 nix 包                                                               |
| 10 | [`scripts/`](scripts/)                                 | 存放专属于本仓库开发用途的脚本文件。                                          |


<!-- END_GEN_README_TREE -->
<!-- dprint-ignore-end -->

## 名称约定

- `funkcia.os.xxx` 存放 NixOS 范围的配置

- `funkcia.hm.xxx` 存放 Home Manager 模块的配置

## Installation Documentations

构建与切换系统使用 `nh os build .#<device>` 与 `nh os switch
--elevation-strategy /run/current-system/sw/bin/run0 .#<device>`。
