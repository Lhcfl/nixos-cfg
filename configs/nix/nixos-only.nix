{ funkcia-target, lib, ... }: {
  config.nix = lib.optionalAttrs (funkcia-target == "nixos") {
    # 优化相同文件
    settings.auto-optimise-store = true;
    optimise.automatic = true;
  };
}
