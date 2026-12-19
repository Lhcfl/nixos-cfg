{
  config,
  lib,
  pkgs,
  utils,
  ...
}:
{
  options.funkcia.os.nocow = {
    target = lib.mkOption {
      type = lib.types.str;
      example = "/home/linca/.local/nocow";
      description = ''
        已关闭 CoW（`chattr +C`）的 btrfs 子卷路径。每个条目会在它下面建一个
        `<id>` 目录存放数据，再把 `source` 换成指向该目录的软链接。

        NOCOW 子卷是独立子卷，btrfs 快照不包含嵌套子卷，所以其中的数据不会被
        `/home` 的快照覆盖，也不会因为共享 extent 而退回 CoW。
      '';
    };

    entries = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            source = lib.mkOption {
              type = lib.types.str;
              example = "/home/linca/.var/app/moe.sable.client/data";
              description = "期望是 NOCOW 的目录。";
            };
            mode = lib.mkOption {
              type = lib.types.enum [
                "link"
                "mount"
              ];
              default = "link";
              description = ''
                `link` 把 `source` 换成指向 `target/<键>` 的软链接；
                `mount` 把 `target/<键>` bind mount 到 `source`。
              '';
            };
          };
        }
      );
      default = { };
      example = {
        "moe.sable.client@data" = {
          source = "/home/linca/.var/app/moe.sable.client/data";
          mode = "mount";
        };
      };
      description = ''
        键是唯一字符串（作为 `target` 下的目录名）。
      '';
    };
  };

  config =
    let
      cfg = config.funkcia.os.nocow;

      # unit 名里不能有 `/`，用可读的 slug + hash 保证合法且唯一
      slugOf =
        id: builtins.replaceStrings [ "+" "?" "=" ] [ "-" "-" "-" ] (lib.strings.sanitizeDerivationName id);

      hashOf = id: builtins.substring 0 8 (builtins.hashString "sha256" id);

      mkUnit =
        id: entry:
        let
          isMount = entry.mode == "mount";
          mountUnit = "${utils.escapeSystemdPath entry.source}.mount";
        in
        lib.nameValuePair "nocow-${slugOf id}-${hashOf id}" {
          description = "Point ${entry.source} at the NOCOW subvolume ${cfg.target}/${id}";
          wantedBy = [ "multi-user.target" ];

          # mount 模式下这条路径会被声明成 fileSystems，建立数据的 unit 必须跑在
          # 它的 .mount 之前，否则开机时挂载会先执行然后因为没有源目录而失败。
          # 但它不能排在 local-fs.target 之后：bind mount 本身 Before=local-fs.target，
          # 而默认服务依赖要求 After=sysinit.target（sysinit.target 又 After=local-fs.target），
          # 会形成排序循环，systemd 会因此把系统标成 degraded。所以 mount 模式关闭
          # 默认依赖，只依赖 NOCOW 子卷所在的挂载和目标路径的挂载。
          before = lib.optional isMount mountUnit;
          unitConfig.DefaultDependencies = !isMount;
          unitConfig.RequiresMountsFor =
            if isMount then [ cfg.target ] else [ entry.source ];

          # link 模式直接把 source 换成软链接，不需要赶在 local-fs.target 之前。
          after = lib.optional (!isMount) "local-fs.target";

          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.concatStringsSep " " [
              (lib.getExe pkgs.funkcia.nocow)
              (lib.escapeShellArg id)
              (lib.escapeShellArg entry.source)
              (lib.escapeShellArg cfg.target)
              (lib.escapeShellArg entry.mode)
            ];
            # 第一次复制可能远超 oneshot 默认的 90 秒
            TimeoutStartSec = "infinity";
            Nice = 19;
            IOSchedulingClass = "idle";
          };
        };
    in
    lib.mkIf (cfg.entries != { }) {
      systemd.services = lib.mapAttrs' mkUnit cfg.entries;

      fileSystems = lib.mapAttrs' (
        id: entry:
        lib.nameValuePair entry.source {
          device = "${cfg.target}/${id}";
          fsType = "none";
          options = [ "bind" ];
        }
      ) (lib.filterAttrs (_: entry: entry.mode == "mount") cfg.entries);
    };
}
