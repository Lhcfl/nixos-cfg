{
  inputs,
  this,
  pkgs,
  lib,
  config,
  ...
}:
{
  this.options.enable = lib.mkEnableOption "nephren";

  config =
    let
      dataDir = "${config.xdg.dataHome}/nephren";
      nephren-package = inputs.nephren.packages.${pkgs.stdenv.hostPlatform.system}.nephren;
      nephren = lib.getExe nephren-package;
    in
    lib.mkIf this.config.enable {
      home.packages = with pkgs; [
        v2rayn
        xray
        nephren-package
      ];

      xdg.dataFile."nephren/geoip.dat".source = "${pkgs.v2ray-rules-dat}/share/v2ray/geoip.dat";
      xdg.dataFile."nephren/geosite.dat".source = "${pkgs.v2ray-rules-dat}/share/v2ray/geosite.dat";

      systemd.user.services.nephren-gen = {
        Unit = {
          Description = "Generate nephren xray config";
        };

        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.runtimeShell} -c ${lib.escapeShellArg "${nephren} gen > ${dataDir}/xray.json"}";
        };

        Install.WantedBy = [ "default.target" ];
      };

      systemd.user.services.xray = {
        Unit = {
          Description = "Xray";
          After = [ "nephren-gen.service" ];
          Requires = [ "nephren-gen.service" ];
        };

        Service = {
          ExecStart = "${pkgs.xray}/bin/xray -c ${lib.escapeShellArg "${dataDir}/xray.json"}";
          Environment = [ "XRAY_LOCATION_ASSET=${dataDir}" ];
          Restart = "on-failure";
          RestartSec = 5;
        };

        Install.WantedBy = [ "default.target" ];
      };
    };
}
