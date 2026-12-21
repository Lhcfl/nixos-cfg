{ inputs, pkgs, ... }: {
  nixpkgs.overlays = [ inputs.crychic.overlays.default ];

  nix.settings.extra-substituters = [ "https://crychic.cachix.org" ];
  nix.settings.extra-trusted-public-keys = [
    "crychic.cachix.org-1:4m+TnbPI+CZ0NxH4elwl8YWX/9HdtwnvxgDVUdrw0cI="
  ];

  environment.systemPackages = with pkgs; [
    crychic
  ];
}
