{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.funkcia.nix;
in
{
  options.funkcia.nix = {
    lix.enable = lib.mkEnableOption "Lix, a fork of Nix";
  };

  config = lib.mkIf cfg.lix.enable {
    nix.package = pkgs.lixPackageSets.stable.lix;

    nixpkgs.overlays = [
      (final: prev: {
        inherit (prev.lixPackageSets.stable)
          nixpkgs-review
          nix-eval-jobs
          nix-fast-build
          colmena
          ;
      })
    ];
  };
}
