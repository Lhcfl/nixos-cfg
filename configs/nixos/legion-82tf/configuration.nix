{
  pkgs,
  funkcia-utils,
  ...
}:
{
  imports =
    map funkcia-utils.files.mkDirModule [
      ./containers
      ./hardware
      ./services
      ./users
    ]
    ++ [
      ./fonts.nix
      ./crychic.nix
    ];

  networking.hostName = "legion-82tf"; # Define your hostname

  funkcia.install-dir = "/home/linca/nixos";

  funkcia.os = {
    presets.pc.enable = true;
    presets.laptop.enable = true;
    presets.cn.enable = true;

    secure-boot.enable = true;

    fingerprint = {
      enable = true;
      todDriver = pkgs.libfprint-2-tod1-elan;
    };

    networking.proxy = "http://127.0.0.1:10808";

    btrbk.home.enable = true;
  };

  funkcia.os.DE = {
    settings.keyring.provider = {
      oo7.tpm2.enable = true;
    };
  };

  sops.age.keyFile = "/var/lib/age/keys.txt";

  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.systemd-boot.sortKey = "wa"; # after auto windows
  # Whether the installation process is allowed to modify EFI boot variables.
  boot.loader.efi.canTouchEfiVariables = true;

  boot.tmp.useTmpfs = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?+
}
