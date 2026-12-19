# AGENTS.md

多设备的个人 NixOS 配置，命名为 **funkcia**。

本文件只写**约定与流程**（不该随时间漂移的东西）。目录结构、设备列表、flake
inputs、 CI、可用的 skill 这类事实会变，不要靠记忆，先现查：

```bash
ls configs/ modules/ packages/ fixes/ scripts/         # 各层有什么
cat flake.nix                                         # inputs 与设备接线
nix flake show                                        # flake 的所有输出
ls .github/workflows/                                 # CI
ls .agents/skills/                                    # 可用的 agent skill
cat utils/files.nix utils/magic.nix                   # funkcia-utils 的 API
cat README.md                                         # 路径约定（自动生成）
fd 'secrets\.yaml$'                                   # sops 加密文件的位置
```

（`README.md` 的“路径约定”由 `scripts/lint/tasks/readme-tree.nu` 生成，是 `nu
scripts/lint/app.nu` 的 `content:readme-tree` 任务，别手改。`docs.md` 同样由
lint 的 `content:docs.md` 任务生成。）

## 结构约定

flake 用 flake-parts 组织。分层决定了改动该放哪：

- 共享 NixOS 模块与预设 → `modules/nixos/`（导出 `nixosModules.default`）
- 共享 Home Manager 模块 → `modules/home/`（导出 `homeModules.default`）
- 设备专属 → `configs/nixos/<hostname>/`
- 用户专属 → `configs/home/<username>/`
- 独立 Home Manager 实例 → `configs/home/<username>@<id>/`（由
  `configs/parts/home.nix` 的 `home.instances` 注册）
- 设备上的用户覆盖 → `configs/nixos/<hostname>/users/<user>/`（叠加在
  `configs/home/<username>/` 之上）
- Nix / nixpkgs 共享配置 → `configs/nix/`（通过 `nixosModules.nixConfig` /
  `homeModules.nixConfig` 注入）
- 对所有设备/用户生效的上游修复（`overrideAttrs`）→ `fixes/`（被前置注入）

`modules/parts/` 是 flake-parts 模块（定义 flake 输出与自定义选项），
`configs/parts/` 是具体的 flake-parts 配置（设备、home 实例、文档、ISO 等）。
`packages/` 下每个子目录是一个 flake-parts 模块，通常以一个
`perSystem.packages.<name>` 加同名 `overlayAttrs` 的形式暴露（名字不一定等于目录
名）。三者都由 `flake.nix` 自动导入。

`configs/install-iso/gui/` 是 ISO 构建目标，被 `configs/parts/install-iso.nix`
拿去组 `nixosSystem`，不在 `nixosConfigurations` 里。

`modules/nixos/`、`modules/home/`、`modules/parts/`、`configs/nix/`、`fixes/` 都
是递归自动导入（`filesystem-modules.mkModule`）。该工具提供了 `this` 注入，
`this.options` 被展开为目录对应模块名。下划线 `_` 开头的文件会被忽略。

## 名称与开关约定

这是写配置时最重要的约定：

- `funkcia.os.*` 存放 NixOS 范围的配置，`funkcia.hm.*` 存放 Home Manager 范围的
  配置。
- 共享能力写在共享模块里，用 `lib.mkEnableOption` 定义开关、`lib.mkIf
  cfg.enable` 守护配置；设备/用户在各自的 `configuration.nix` / `home.nix` 里
  opt-in： `funkcia.os.<name>.enable = true;`。
- 只为单一设备做的配置无需抽象，直接放在该设备的目录里。当出现两台设备共享同一份
  配置时，再把它抽象成一个共享的服务配置（`funkcia.os.*` 开关），由各设备
  opt-in。
- 用户级开关以**用户名**为命名空间（`<username>.*`），例如用户名 linca 的
  `linca.play`、`linca.work`、`linca.sops`。
- GUI 程序放该用户的 `configs/home/<username>/gui/`（而非 `programs/`），每份配
  置自己用 `funkcia.hm.gui.enable` 守护。

## 代码风格

- `let ... in` 写在**用到它的地方**，不要把声明全堆在文件顶上：
  - 在 `config` 里用 → `config = let ... in { ... };`
  - 在 `config.xxx.yyy` 里用 → `config.xxx.yyy = let ... in ...;`
  - 其它属性值（`options.*`、`perSystem` 之类）同理。

## 不要过度求证

回答或做事时，投入的精力与任务本身相称。用户只是让你解释一个概念、问一个「怎么
做」时，直接用已有知识回答即可；**不要**为了求证众所周知的行为去 curl/阅读上游源
码、翻手册、做多轮实验，也不要为了显得严谨而堆砌引用。只有在以下情况才需要深入调
查：

- 用户明确要求查证或给出依据；
- 这会写进仓库、改动真实配置，且正确性无法凭常识判断；
- 现有知识确实不足以给出可靠答案。

不要用大段源码和长上下文来回答一个几句话能说清的问题。

## 不要自我怀疑式地反复求证

一旦有了结论，就直接说结论，不要回过头来假设「是不是其实我错了」「是不是它其实遵
守了只是用法不对」，再设计第二第三轮实验去推翻自己。用户让你查 A，你验证完 A 就
报 A，不要顺手把 A 的每个边角、每种写法都再试一遍。

只有当**已有结论本身出现明显矛盾或反例**，或用户明确要求继续深挖时，才继续查。不
确定就直说不确定，别用一堆冗余验证来对冲。

## 问「为什么」时先回答直接原因

用户问「为什么」时，第一优先级是回答**直接原因**，不要先攒证据，也不要急着动手
改。发现最可能的原因后直接先汇报；之后再让用户决定要不要继续深挖或者动手修改。只
有用户明确要求修改时，才改文件或执行修复。

## 如何添加、修改一个系统功能

在该项目中，当用户说“帮我安装”的时候，默认指的是用 Nix 的方式安装，应该先在本地
和互联网上搜索是否有 Nix 的解决方案。如果没有，再询问用户如何解决。对于有 Nix 的
解决方案，应当：

0. 确定当前机器。使用 `hostname` 确定当前机器名（在本仓库中设备名总是等于
   hostname，`nixosConfigurations` 也用这个名字；例外是
   `configs/install-iso/gui/`，它不是设备）。

1. 确定模块范围。判断这属于哪一层配置（见上文“结构约定”）。

   若改动全局共享模块，会影响所有设备，先向用户确认影响面；若只涉及
   `configs/nixos/<hostname>/` 或 `configs/home/<username>/`，可直接进行。

2. 先搜索是否有现成模块。在项目本地用 `rg` 搜现成的 `funkcia.os.` /
   `funkcia.hm.` 开关与实现。如果有共用模块，思考对它修改会造成多少影响。

3. 引入包、选项、模块之前，先搜索。

**不要自己造轮子**

- home-manager 选项：`nh search options {keyword} --scope=home-manager`
- NixOS 选项：`nh search options {keyword} --scope=nixpkgs`
- 都搜不到再找包：`nh search packages {keyword}`

能用 options 打开的，不要用添加包的方式打开。能复用现成 options 的，不要自己造轮
子。写 `mkOption` 时优先复用 `lib.types.*` 与 `pkgs.formats.<fmt>
{}.type/.generate`，参考 `.agents/skills/write-option`。

## 如何验证某个选项是否打开

如果为了测试某个选项在当前 flake 下是否打开，你**必须**使用 `nixos-option
{option-name}`，例如 `nixos-option hardware.nvidia.powerManagement.enable`。这是
因为某些选项可能在外部模块、其他flake、其他选项默认值下隐式被打开。

注意 `nixos-option` 求值的是当前修改后的 flake 的值，不是 /run/current-system 已
经生效的值。

## 求值与隔离测试

不是所有改动都值得 build 整个系统。多数情况下先用求值确认选项/类型正确：

```bash
nix eval .#nixosConfigurations.HOST.config.<option>          # 单值
nix eval --json .#nixosConfigurations.HOST.config.<option>   # JSON（列表/结构体）
nix eval --raw  .#nixosConfigurations.HOST.config.<option>   # 字符串
```

home-manager 选项挂在
`nixosConfigurations.HOST.config.home-manager.users.USER.*`。

隔离测试单个模块（不加载整机）：

```bash
nu scripts/test-module/app.nu /tmp/example.nix
```

`.agents/skills/` 下有更详细的排查清单与陷阱。

## 构建和测试

重要：在构建和测试前，由于 flake 的特性，必须 `git add` 新增的文件，否则文件不生
效。

只为**本机**（`hostname`）做完整构建；其他设备的 host 跳过 build（会下载大
closure），改用上面的求值验证。

使用

```bash
nh os build .#device-name -o result-{device-name}
```

构建。对于本机，额外使用

```bash
nvd diff /run/current-system result-{device-name}
```

计算差异，防止配置更改产生不必要的变化。

如果用户需要 switch 系统，使用 `nh os switch --elevation-strategy
/run/current-system/sw/bin/run0` 使用 run0 提权。

## 提交

### 检查 lint

在提交前，先在根目录运行

```bash
nu scripts/lint/app.nu
```

检查 format 和 lint 问题；使用

```bash
nu scripts/lint/app.nu -f
```

自动修复可以修复的问题。

### Commit 格式规范

- 作为 NixOS 配置仓库，传统的 `feat` `refactor` 之类的 type 没有意义，不写
- 使用 `part (scope): subject` 作为格式
- part 是改动的哪个部位。下面列出一些例子：
  - 改动 `configs/nixos/legion-82tf` 时，part 是 `legion-82tf`
  - 改动 `configs/nixos/legion-82tf/users/linca` 时，part 是 `legion-82tf/linca`
  - 改动 `configs/home/linca` 时，part 是 `linca`
  - 改动 `packages/commit` 时，part 是 `packages`
  - 改动 `modules/parts/` 或 `configs/parts/` 时，part 是 `parts`
- 最前面加一个与改动最贴切的 emoji，后接一个空格
- subject 的语言与改动内容保持一致，不超过 72 个字符
- 确有需要时，空一行后补充正文

例如：`✨ package (commit): 生成带 emoji 前缀的 commit message`

**不要调用仓库自带的 `commit` 命令**（`packages/commit/`，即 `shell-auto-pi
commit`，也包括 `nu packages/commit/app.nu`）：它本身只是再唤起一个 AI 去猜
commit message。你自己就是 Agent，commit message 必须由**你亲自**按上面的格式撰
写，然后直接 `git commit`。只有用户明确要求时才使用该命令。

### Agent 共同作者

当且仅当当前改动的**内容**而非 commit message 是由 Agent 生成的时候，commit 记录

```
Co-Authored-By: 模型名 <使用的 agent 对应的 github bot（如果你知道自己是谁）>
```

例如，`Co-Authored-By: Claude Sonnet 4`

如果你不知道自己对应的 Github bot，则不添加邮箱。

## 安全须知

### 凭据内容严禁阅读

被 sops 引用的 `secrets.yaml`、Secret Service 里的条目（gnome-keyring / oo7 /
kwallet）、TPM credential、ssh key、各类 token 文件、浏览器保存的密码、环境变量
中的 token —— 这些内容都属于用户的凭据。**严禁以任何方式阅读其内容**，包括但不限
于：

- 直接读取：`cat` / `bat` / `strings` / `base64` / `jq` 取 secret 字段等；
- 解密：`sops -d`、`age -d`、`systemd-creds decrypt`、`gpg -d`；
- 通过程序接口读取：`oo7-cli lookup`、`secret-tool lookup`、`pass show`、`bw
  get` 等（包括「抽查一条看能不能读」这种理由）；
- 把内容落到命令输出、临时文件或日志里（临时文件默认 0644，同机其他用户可读）；
- 翻用户的 shell 历史、session 日志、终端记录去找凭据。

需要判断状态时，**连元信息也不要自己查**——是否存在、条目数量、label、属性名、权
限位、界面列表都不行：把命令给用户，由用户执行，再由用户决定告诉你什么。

### 凭据操作交给用户执行

涉及凭据的读取、迁移、导出、轮换、删除，**不要代劳**：写出完整步骤与命令，让用户
自己执行、自己判断（写脚本绕过限制同样不行，脚本也由用户运行）。

如果已经无意中看到了内容，立即停止、明确说出看到了什么，并给出轮换或清理方案，不
要静默略过。

## Agent 工具配置

`.commandcode/`、`.pi/`、`.agents/`、`opencode.json` 是本仓库的 agent 配置，纳入
版本管理（`.pi/tasks` 除外）。`.commandcode/taste/` 是学习到的用户偏好，只读，勿
手改。
