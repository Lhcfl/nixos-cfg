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
      inherit (filesystem-modules) mkModule;

      NAME = "funkcia";

      funkcia-utils = {
        projectPath = path: ./. + path;
      }
      // (lib.packagesFromDirectoryRecursive {
        callPackage = file: _: import file { inherit lib; };
        directory = ./utils;
      });

      flake = {
        flakeModules.default = mkModule {
          directory = ./modules/parts;
        };

        nixosModules.default = mkModule {
          directory = ./modules/nixos;
          base = [ NAME ] ++ [ "os" ];
        };

        homeModules.default = mkModule {
          directory = ./modules/home;
          base = [ NAME ] ++ [ "hm" ];
        };

        nixosModules.nixConfig = mkModule {
          directory = ./configs/nix;
          _module.args = {
            funkcia-target = "nixos";
          };
        };

        homeModules.nixConfig = mkModule {
          directory = ./configs/nix;
          _module.args = {
            funkcia-target = "home";
          };
        };

        nixosModules.fixes = mkModule {
          directory = ./fixes;
        };
      };

    in
    inputs.flake-parts.lib.mkFlake
      {
        inherit inputs;
        specialArgs = { inherit funkcia-utils; };
      }
      {
        inherit flake;

        imports = [
          flake.flakeModules.default
          (funkcia-utils.files.mkDirModule ./packages)
          (funkcia-utils.files.mkDirModule ./configs/parts)
        ];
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

    crychic.url = "github:crychic-dev/crychic/canary";

    iets.url = "github:numtide/iets";
  };
}
