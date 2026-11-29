{ ... }:
let
  name = "chromium-markdown-reader";
in
{
  perSystem = { pkgs, config, ... }: {
    packages.${name} = pkgs.callPackage ./package.nix { };

    overlayAttrs.${name} = config.packages.${name};
  };
}
