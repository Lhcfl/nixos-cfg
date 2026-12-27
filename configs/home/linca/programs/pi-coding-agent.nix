{
  pkgs,
  config,
  lib,
  ...
}:
{
  options.linca.agents.pi.enable =
    lib.mkEnableOption ''
      enable pi agent
    ''
    // {
      default = config.linca.agents.enable;
      defaultText = lib.literalExpression "config.linca.agents.enable";
    };

  config = lib.mkIf config.linca.agents.pi.enable (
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
            "npm:pi-extension-watchdog"
          ];
        };

        # bash 工具未给出 timeout 时注入默认 3 秒，并在被它杀掉后提醒 agent。
        home.file.".pi/agent/extensions/bash-timeout.ts".source = ../assets/pi-bash-timeout.ts;

        home.file.".pi/agent/APPEND_SYSTEM.md".text = ''
          在执行任何命令前，总是一句话简要总结当前上下文，和当前命令的目的，然后继续执行
        '';
      }

      (lib.mkIf config.linca.sops.enable {
        sops.secrets.deepseek-api-key = { };
        sops.secrets.zai-cn-api-key = { };
        sops.secrets.mimo-api-key = { };
        sops.secrets.command-code-api-key = { };
        sops.secrets.neonapi-api-key = { };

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
          neonapi = {
            type = "api_key";
            key-path = config.sops.secrets."neonapi-api-key".path;
          };
        };
      })
    ]
  );
}
