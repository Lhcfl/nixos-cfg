{
  lib,
  config,
  osConfig,
  ...
}:
{
  config = lib.mkIf (osConfig.funkcia.os.presets.cn.enable or false) (
    lib.mkMerge [
      {
        funkcia.hm.programs.nephren = {
          enable = true;
        };
      }

      (lib.mkIf config.linca.sops.enable {
        sops.secrets."nephren-config.toml" = {
          format = "binary";
          sopsFile = ./config.toml;
        };

        xdg.configFile."nephren/config.toml".source =
          config.lib.file.mkOutOfStoreSymlink
            config.sops.secrets."nephren-config.toml".path;
      })
    ]
  );
}
