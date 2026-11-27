{
  lib,
  config,
  pkgs,
  ...
}:
# 暂时关掉这个模块。当前 llm-agents 的 chatgpt 构建出错。
{
  options.linca.agents.enable = lib.mkEnableOption ''
    many agents
  '';

  config = lib.mkIf config.linca.agents.enable (
    lib.mkMerge [
      # GPT: 先关掉
      (lib.mkIf false {
        home.packages = with pkgs; [
          llm-agents.chatgpt
        ];
      })

      # google
      (lib.mkIf true {
        home.packages = with pkgs; [
          llm-agents.antigravity-cli
        ];
      })
    ]
  );
}
