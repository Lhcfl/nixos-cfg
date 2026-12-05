{
  description = ''
    不会有人真的看简介吧？ - a flake file for my configurations.
  '';

  outputs =
    inputs@{
      self,
      flake-parts,
      nixpkgs,
      lanzaboote,
      home-manager,
      sops-nix,
      disko,
      misskey-media-proxy,
      nixos-hardware,
      filesystem-modules,
      nix-index-database,
      plum-nix,
      flake-cloudreve,
      llm-agents,
      tessera,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      funkcia-utils = {
        projectPath = path: ./. + path;
      }
      // (lib.packagesFromDirectoryRecursive {
        callPackage = file: _: import file { inherit lib; };
        directory = ./utils;
      });

      flakeModules.default = filesystem-modules.mkModule { directory = ./parts; };
    in
    inputs.flake-parts.lib.mkFlake
      {
        inherit inputs;
        specialArgs = { inherit funkcia-utils; };
      }
      {
        imports = [
          flake-parts.flakeModules.easyOverlay
          home-manager.flakeModules.home-manager
          flakeModules.default
          (funkcia-utils.files.mkDirModule ./packages)
        ];

        # aarch64-linux 只用于构建 installer-iso（见 packages/installer-iso）；
        # 设备与 home 配置仍只针对 x86_64-linux。
        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];

        nixos = {
          sharedModules = [
            ./home/home-manager.nix
            (filesystem-modules.mkModule { directory = ./fixes; })
            home-manager.nixosModules.home-manager
            sops-nix.nixosModules.sops
            self.nixosModules.default
            self.nixosModules.nur
          ];

          devices = {
            legion-82tf.imports = [
              ./devices/legion-82tf/configuration.nix
              self.nixosModules.llm-agents
              self.nixosModules.rust-overlay
              lanzaboote.nixosModules.lanzaboote
              nixos-hardware.nixosModules.lenovo-legion-16iah7h
            ];

            dell-workstation.imports = [
              ./devices/dell-workstation/configuration.nix
              self.nixosModules.llm-agents
              self.nixosModules.rust-overlay
            ];

            flying-fish.imports = [
              disko.nixosModules.disko
              misskey-media-proxy.nixosModules.default
              flake-cloudreve.nixosModules.default
              ./devices/flying-fish/configuration.nix
            ];
          };
        };

        # ======================================
        #  Home Manager Configurations
        # ======================================
        home = {
          debian-82tf.system = "x86_64-linux";
          debian-82tf.config = { ... }: {
            imports = [ ./home/linca/home.nix ];
            home.stateVersion = "26.05";
            linca.sops.enable = false;
          };
        };

        flake = {
          inherit flakeModules;

          homeModules.default = filesystem-modules.mkModule {
            directory = ./home/modules;
            base = [
              "funkcia"
              "hm"
            ];
          };

          homeModules.shared.imports = [
            nix-index-database.homeModules.default
            plum-nix.homeModules.default
            sops-nix.homeManagerModules.sops
            tessera.homeModules.default
          ];
        };
      };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    filesystem-modules.url = "github:Lhcfl/filesystem-modules";
    filesystem-modules.inputs.nixpkgs-lib.follows = "nixpkgs";

    lanzaboote.url = "github:nix-community/lanzaboote/v1.1.0";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    #nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";
    #nix-vscode-extensions.inputs.nixpkgs.follows = "nixpkgs";

    yazi-everforest-medium.url = "github:Chromium-3-Oxide/everforest-medium.yazi";
    yazi-everforest-medium.flake = false;

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    plum-nix.url = "github:Lhcfl/plum-nix";

    zen-browser.url = "github:youwen5/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs";

    nix-kdl.url = "github:Lhcfl/nix-kdl";

    tessera.url = "github:Lhcfl/tessera";
    tessera.inputs.nix-kdl.follows = "nix-kdl";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    nuschtos-search.url = "github:NuschtOS/search";
    nuschtos-search.inputs.nixpkgs.follows = "nixpkgs";
    nuschtos-search.inputs.nix-index-database.follows = "nix-index-database";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    misskey-media-proxy.url = "github:Lhcfl/media-proxy";
    misskey-media-proxy.inputs.nixpkgs.follows = "nixpkgs";
    misskey-media-proxy.inputs.flake-parts.follows = "flake-parts";

    linquebot_rs.url = "github:Lhcfl/Linquebot_rs";

    shell-auto-pi.url = "github:Lhcfl/shell-auto-pi";
    shell-auto-pi.inputs.nixpkgs.follows = "nixpkgs";

    nixos-hardware.url = "github:NixOS/nixos-hardware";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";

    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";

    flake-cloudreve.url = "github:Lhcfl/flake-cloudreve";
    flake-cloudreve.inputs.nixpkgs.follows = "nixpkgs";
    flake-cloudreve.inputs.flake-parts.follows = "flake-parts";

    llm-agents.url = "github:numtide/llm-agents.nix";

    nur.url = "github:nix-community/NUR";
    nur.inputs.nixpkgs.follows = "nixpkgs";
    nur.inputs.flake-parts.follows = "flake-parts";

    # 自己的 NUR 包，尚未进入 nix-community/NUR
    lhcfl-nur.url = "github:Lhcfl/nur-packages";
    lhcfl-nur.inputs.nixpkgs.follows = "nixpkgs";
  };
}
