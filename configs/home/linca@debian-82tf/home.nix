{ ... }: {
  imports = [
    ../linca/home.nix
  ];
  home.stateVersion = "26.05";
  home.sessionVariables.NH_HOME_FLAKE = "/home/linca/nixos-cfg#linca@debian-82tf";

  linca.sops.enable = false;
}
