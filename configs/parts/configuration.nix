{
  inputs,
  ...
}:
let
  inherit (inputs)
    flake-parts
    home-manager
    ;
in
{
  imports = [
    flake-parts.flakeModules.easyOverlay
    home-manager.flakeModules.home-manager
  ];

  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];
}
