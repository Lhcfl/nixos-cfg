# https://github.com/numtide/llm-agents.nix
{ inputs, ... }:
let
  module = {
    nixpkgs.overlays = [ inputs.llm-agents.overlays.shared-nixpkgs ];

    nix.settings = {
      extra-substituters = [ "https://cache.numtide.com?priority=60" ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };
  };
in
{
  flake.nixosModules.llm-agents = module;
  flake.homeModules.llm-agents = module;
}
