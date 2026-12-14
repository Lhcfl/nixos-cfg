{
  config,
  lib,
  pkgs,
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
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        "moe.sable.client@data" = "/home/linca/.var/app/moe.sable.client/data";
      };
      description = ''
        键是唯一字符串（作为 `target` 下的目录名），值是期望是 NOCOW 的目录，
        该目录会被替换成指向 `target/<键>` 的软链接。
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
        id: source:
        lib.nameValuePair "nocow-${slugOf id}-${hashOf id}" {
          description = "Point ${source} at the NOCOW subvolume ${cfg.target}/${id}";
          wantedBy = [ "multi-user.target" ];
          after = [ "local-fs.target" ];
          unitConfig.RequiresMountsFor = [ source ];

          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.concatStringsSep " " [
              (lib.getExe pkgs.funkcia.nocow)
              (lib.escapeShellArg id)
              (lib.escapeShellArg source)
              (lib.escapeShellArg cfg.target)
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
    };
}
