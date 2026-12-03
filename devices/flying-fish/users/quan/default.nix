{ pkgs, ... }: {
  funkcia.os.user.quan = {
    ssh-login.enable = true;
  };

  users.users.quan = {
    shell = pkgs.fish;
    extraGroups = [ "docker" ];
    openssh.authorizedKeys.keys = [
    ];
  };

  home-manager.users.quan = {
    imports = [ ./home.nix ];
    home.stateVersion = "26.05";
  };

  networking.firewall.allowedTCPPorts = [ 4430 ];
}
