# https://github.com/nix-community/NUR
{ inputs, ... }:
let
  module = {
    nixpkgs.overlays = [ inputs.nur.overlays.default ];
  };
in
{
  flake.nixosModules.nur = module;
  flake.homeModules.nur = module;
}
