{
  this,
  lib,
  ...
}:
{
  this.options.conf = lib.mkOption {
    type = lib.types.nullOr lib.types.lines;
    default = null;
    example = ''
      <dir>/some/font/dir</dir>
    '';
    description = ''
      追加到系统 fontconfig `local.conf` 的 XML **片段**。

      片段里不要自带 `<?xml version="1.0"?>`、`<!DOCTYPE ...>` 与
      `<fontconfig>` 根元素——外壳由本模块统一提供：一旦有任何片段，
      就用 `lib.mkOrder 0` / `lib.mkOrder 9999` 把整份文档包起来；
      为 `null`（默认）时不插入任何外壳，也不碰其它模块写入的内容。

      多个模块可以同时设置，值会按模块顺序拼接在一起。
    '';
  };

  config = lib.mkIf (this.config.conf != null) (
    lib.mkMerge [
      {
        fonts.fontconfig.localConf = lib.mkOrder 0 ''
          <?xml version="1.0"?>
          <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
          <fontconfig>
        '';
      }

      # 片段本身放在中间，其它模块仍可以用 mkOrder 插到它前面或后面。
      { fonts.fontconfig.localConf = lib.mkOrder 1000 this.config.conf; }

      {
        fonts.fontconfig.localConf = lib.mkOrder 9999 ''
          </fontconfig>
        '';
      }
    ]
  );
}
