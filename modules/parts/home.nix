{
  inputs,
  funkcia-utils,
  self,
  this,
  lib,
  ...
}:
let
  inherit (inputs) nixpkgs home-manager;
in
{
  this.options = {
    definitions = lib.mkOption {
      type = lib.types.path;
      description = ''
        Path to the home definitions directory.
      '';
    };

    sharedModules = lib.mkOption {
      type = lib.types.listOf lib.types.raw;
      default = [ ];
      description = ''
        Home manager modules shared across all home instances. These are prepended to each
        instances's module list.
      '';
      example = lib.literalExpression ''
        [
          sops-nix.homeModules.sops
        ]
      '';
    };

    instances = lib.mkOption {
      description = ''
        Standalone home-manager configurations for the funkcia flake. Each
        attribute name becomes a `homeConfigurations.<name>` output, with a
        corresponding `checks.<system>.<name>_activationPackage` check.
      '';

      type = lib.types.attrsOf (
        lib.types.enum [
          "x86_64-linux"
        ]
      );
    };
  };

  config.flake.homeModules.shared = { ... }: {
    imports = this.config.sharedModules;
  };

  config.flake.homeConfigurations = lib.flip lib.mapAttrs this.config.instances (
    name: system:
    home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.${system};

      modules = [
        self.homeModules.default
        self.homeModules.shared
        # 补充 nixConfig
        self.homeModules.nixConfig
        self.homeModules.nur
        (this.config.definitions + /${name}/home.nix)
      ];

      extraSpecialArgs = {
        inherit inputs funkcia-utils self;
      };
    }
  );

  config.flake.checks = lib.pipe this.config.instances [
    lib.attrsToList
    (lib.groupBy ({ value, ... }: value))
    (lib.mapAttrs (
      _: instances:
      lib.listToAttrs (
        map (instance: {
          name = "${instance.name}_activationPackage";
          value = self.homeConfigurations.${instance.name}.activationPackage;
        }) instances
      )
    ))
  ];
}
