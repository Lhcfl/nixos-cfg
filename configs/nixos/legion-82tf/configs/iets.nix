{ inputs, ... }: {
  imports = [ inputs.iets.nixosModules.default ];
  iets.classic.enable = true;
}
