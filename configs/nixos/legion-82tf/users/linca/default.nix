{ pkgs, funkcia-utils, ... }: {
  funkcia.os = {
    user.linca = {
      is-admin = true;
    };

    nocow = {
      target = "/home/linca/.local/nocow";

      entries = {
        "moe.sable.client@data".mode = "mount";
        "moe.sable.client@data".source = "/home/linca/.var/app/moe.sable.client/data";
        "moe.crychic@data".source = "/home/linca/.local/share/crychic.moe";
        "moe.crychic@cache".source = "/home/linca/.cache/crychic.moe";
        "com.tencent.qq@data".source = "/home/linca/.config/QQ";
      };
    };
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

  programs.localsend.enable = true;
}
