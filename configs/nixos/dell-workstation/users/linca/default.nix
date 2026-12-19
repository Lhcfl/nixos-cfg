{ pkgs, funkcia-utils, ... }: {
  funkcia.os.user.linca = {
    is-admin = true;
    ssh-login.enable = true;
  };

  users.users.linca = {
    shell = pkgs.fish;
    description = "Calorie Zero";
  };

  home-manager.users.linca = {
    imports = [
      (funkcia-utils.projectPath /configs/home/linca/home.nix)
      ./home.nix
    ];
    home.stateVersion = "26.05";
  };
}
