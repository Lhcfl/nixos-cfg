{
  inputs,
  self,
  funkcia-utils,
  ...
}:
let
  inherit (inputs)
    home-manager
    sops-nix
    lanzaboote
    nixos-hardware
    disko
    misskey-media-proxy
    flake-cloudreve
    ;
in
{
  nixos.sharedModules = [
    {
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;

        # home manager use 'extraSpecialArgs'
        extraSpecialArgs = {
          inherit inputs funkcia-utils;
        };

        sharedModules = [
          self.homeModules.shared
          self.homeModules.default
        ];

        backupFileExtension = "hm.old";
      };
    }

    home-manager.nixosModules.home-manager
    sops-nix.nixosModules.sops
    self.nixosModules.nixConfig
    self.nixosModules.fixes
    self.nixosModules.default
    self.nixosModules.nur
  ];

  nixos.devices = {
    legion-82tf.imports = [
      ../nixos/legion-82tf/configuration.nix
      self.nixosModules.llm-agents
      self.nixosModules.rust-overlay
      lanzaboote.nixosModules.lanzaboote
      nixos-hardware.nixosModules.lenovo-legion-16iah7h
    ];

    dell-workstation.imports = [
      ../nixos/dell-workstation/configuration.nix
      self.nixosModules.llm-agents
      self.nixosModules.rust-overlay
    ];

    flying-fish.imports = [
      ../nixos/flying-fish/configuration.nix
      disko.nixosModules.disko
      misskey-media-proxy.nixosModules.default
      flake-cloudreve.nixosModules.default
    ];
  };
}
