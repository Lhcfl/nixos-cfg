{ ... }:
let
  name = "gui-screenrec";
in
{
  perSystem = { pkgs, config, ... }: {
    packages.${name} = pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = with pkgs; [
        nodejs-slim
        slurp
        wl-screenrec
        libnotify
      ];
      text = ''
        exec node ${./app.mjs} "$@"
      '';
      meta = {
        description = "框选录屏，通知栏「停止」按钮结束录制";
        mainProgram = name;
      };
    };

    overlayAttrs.${name} = config.packages.${name};
  };
}
