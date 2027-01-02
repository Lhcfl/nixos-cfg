{
  pkgs,
  config,
  lib,
  modulesPath,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot = {
    initrd.availableKernelModules = [
      "xhci_pci"
      "thunderbolt"
      "nvme"
      "usbhid"
      "usb_storage"
      "sd_mod"
      "rtsx_pci_sdmmc"
    ];
    initrd.kernelModules = [ ];
    kernelModules = [ "kvm-intel" ];
    extraModulePackages = [ ];
  };

  fileSystems =
    let
      btrfs-device = "/dev/disk/by-uuid/353db29e-70df-4f30-ab7f-33bfc094112b";
    in
    {
      "/media/btrfs-root" = {
        device = btrfs-device;
        fsType = "btrfs";
        options = [ "compress=zstd:3" ];
      };
      "/" = {
        device = btrfs-device;
        fsType = "btrfs";
        options = [
          "subvol=@"
          "compress=zstd:3"
        ];
      };
      "/home" = {
        device = btrfs-device;
        fsType = "btrfs";
        options = [
          "subvol=@home"
          "compress=zstd:3"
        ];
      };
      "/home/linca/.cache" = {
        device = btrfs-device;
        fsType = "btrfs";
        options = [
          "subvol=@linca-cache"
          "compress=zstd:3"
        ];
      };
      "/home/linca/.local/nocow" = {
        device = btrfs-device;
        fsType = "btrfs";
        options = [ "subvol=@linca-nocow" ];
      };
      "/boot" = {
        device = "/dev/disk/by-uuid/7E2C-2BF1";
        fsType = "vfat";
        options = [
          "fmask=0022"
          "dmask=0022"
        ];
      };
      "/media/c" = {
        device = "/dev/disk/by-label/Windows";
        fsType = "ntfs3";
        options = [
          "ro"
          "nofail"
        ];
      };
      "/media/d" = {
        device = "/dev/disk/by-label/Data";
        fsType = "ntfs3";
        options = [
          "ro"
          "nofail"
        ];
      };
      "/media/share" = {
        device = "/dev/disk/by-label/shared-data";
        fsType = "exfat";
        options = [
          "gid=${toString config.users.groups.wheel.gid}"
          "dmask=002"
          "fmask=113"
          "nofail"
        ];
      };
    };

  swapDevices = [
    { device = "/dev/disk/by-uuid/8d199324-a195-4f75-98c4-5e9f4e57f4ca"; }
  ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # The internal display is driven by the Intel iGPU (Alder Lake P). Provide a
  # VA-API driver so browsers (Zen/Firefox) can hardware-decode video.
  # hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  # added by nixos-hardware.nixosModules.lenovo-legion-16iah7h

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
