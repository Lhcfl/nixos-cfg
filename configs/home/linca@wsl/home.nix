{
  self,
  pkgs,
  ...
}:
{
  home.stateVersion = "27.05";
  home.sessionVariables.NH_HOME_FLAKE = "/home/linca/nixos-cfg#linca@wsl";
  nix.package = pkgs.nix;

  imports = [
    ../linca/home.nix
    self.homeModules.llm-agents
  ];

  linca.sops.enable = false;

  programs.gh.enable = true;

  funkcia.hm = {
    language-sdk.nix.enable = true;
    language-sdk.javascript.enable = true;
  };

  linca.agents.pi.enable = true;
}
