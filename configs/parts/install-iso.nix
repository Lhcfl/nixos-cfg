{
  inputs,
  funkcia-utils,
  self,
  config,
  ...
}:
{
  perSystem =
    {
      system,
      ...
    }:
    let
      nixos = inputs.nixpkgs.lib.nixosSystem {
        inherit system;

        specialArgs = {
          inherit inputs funkcia-utils self;
        };

        modules = config.nixos.sharedModules ++ [
          (funkcia-utils.projectPath /configs/install-iso/gui/configuration.nix)
        ];
      };
    in
    {
      packages.installer-iso = nixos.config.system.build.isoImage;
    };
}
