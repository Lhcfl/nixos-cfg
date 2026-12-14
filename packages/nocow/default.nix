{ lib, ... }:
let
  name = "nocow";
in
{
  perSystem =
    { pkgs, config, ... }:
    {
      packages.${name} = pkgs.writeShellApplication {
        name = "nocow";
        runtimeInputs = [
          pkgs.uutils-coreutils-noprefix
          pkgs.util-linux
        ];

        text = builtins.readFile ./nocow.bash;

        meta = {
          description = "Rebuild a btrfs directory with NOCOW (chattr +C) enabled";
          mainProgram = "nocow";
          platforms = pkgs.lib.platforms.linux;
        };
      };

      overlayAttrs.${name} = config.packages.${name};
    };
}
