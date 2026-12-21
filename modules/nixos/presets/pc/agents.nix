{
  lib,
  this,
  pkgs,
  ...
}:
let
  pi-coding-agent = pkgs.llm-agents.pi or pkgs.pi-coding-agent;
in
{
  this.options.enable = lib.mkEnableOption "agents";

  config = lib.mkIf this.config.enable {
    environment.systemPackages = [
      pi-coding-agent
    ];
  };
}
