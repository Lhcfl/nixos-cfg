{ funkcia-utils, ... }: {
  home.stateVersion = "27.05";
  imports = [
    (funkcia-utils.projectPath /home/linca/home.nix)
  ];

  linca.sops.enable = false;

  programs.gh.enable = true;

  funkcia.hm = {
    language-sdk.nix.enable = true;
  };
}
