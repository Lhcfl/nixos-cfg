{ ... }: {
  imports = [
    ../linca/home.nix
  ];
  home.stateVersion = "26.05";
  linca.sops.enable = false;
}
