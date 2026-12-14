{
  pkgs,
  config,
  lib,
  ...
}:
{
  config = lib.mkIf config.linca.work.enable (
    lib.mkMerge [
      {
        home.packages = [
          pkgs.funkcia.commit
        ];

        funkcia.hm.programs.pi = {
          enable = true;
          settings.packages = [
            "pi-skills"
            "npm:@xynogen/pix-sudo"
            "npm:pi-agent-browser-native"
            "npm:pi-background-tasks@latest"
            "npm:pi-commandcode-provider"
            "npm:pi-token-speed"
            "npm:pi-better-render"
          ];
          settings = {
            shellPath = "${lib.getExe pkgs.nushell}";
            shellCommandPrefix = "source ${../assets/pi-agent-config.nu}";
          };
        };

        home.file.".pi/agent/APPEND_SYSTEM.md".text = ''
          Your bash tool is replaced by nushell. Use nushell syntax.
        '';

        # bash 工具未给出 timeout 时注入默认 3 秒，并在被它杀掉后提醒 agent。
        home.file.".pi/agent/extensions/bash-timeout.ts".source = ../assets/pi-bash-timeout.ts;
      }

      (lib.mkIf config.linca.sops.enable {
        sops.secrets.deepseek-api-key = { };
        sops.secrets.zai-cn-api-key = { };
        sops.secrets.mimo-api-key = { };
        sops.secrets.command-code-api-key = { };

        funkcia.hm.programs.pi.auth = {
          deepseek = {
            type = "api_key";
            key-path = config.sops.secrets."deepseek-api-key".path;
          };
          zai-coding-cn = {
            type = "api_key";
            key-path = config.sops.secrets."zai-cn-api-key".path;
          };
          xiaomi = {
            type = "api_key";
            key-path = config.sops.secrets."mimo-api-key".path;
          };
          command-code = {
            type = "api_key";
            key-path = config.sops.secrets."command-code-api-key".path;
          };
        };
      })
    ]
  );
}
