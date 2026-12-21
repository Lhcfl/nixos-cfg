{
  lib,
  config,
  ...
}:
{
  options.funkcia.hm.language-sdk.go.enable = lib.mkEnableOption "go SDK";

  config = lib.mkIf config.funkcia.hm.language-sdk.go.enable {
    programs.go.enable = true;
    programs.go.env = {
      GOPATH = [ "${config.xdg.cacheHome}/go" ];
    };
  };
}
