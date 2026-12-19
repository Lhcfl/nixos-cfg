{ self, inputs, ... }:
let
  inherit (inputs)
    nix-index-database
    plum-nix
    sops-nix
    tessera
    ;
in
{
  home.definitions = ../home;

  home.sharedModules = [
    nix-index-database.homeModules.default
    plum-nix.homeModules.default
    sops-nix.homeManagerModules.sops
    tessera.homeModules.default
  ];

  home.instances = {
    "linca@debian-82tf" = "x86_64-linux";
    "linca@wsl" = "x86_64-linux";
  };
}
