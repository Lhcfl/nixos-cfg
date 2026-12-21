{
  pkgs,
  lib,
  funkcia-utils,
  ...
}:
{
  imports = [
    ./fish/greeter.nix
    ./systemd/my-tips.nix
    (funkcia-utils.files.mkDirModule ./programs)
  ];

  funkcia.hm = {
    # wine.enable = true;
    language-sdk = {
      cpp.enable = true;
      javascript.enable = true;
      nix.enable = true;
      python.enable = true;
      go.enable = true;
    };
  };

  linca = {
    work.enable = true;
    play.enable = true;
    tex.enable = true;
    gpg.pk.enable = true;
  };

  home.packages = with pkgs; [
    ruby
    libwebp # cwebp / dwebp / gif2webp 等图片转换工具
    stamp
  ];

  programs.ssh.settings = {
    "github.com" = {
      user = "Lhcfl";
      hostname = "github.com";
      identityFile = "~/.ssh/id_ed25519.github";
      addKeysToAgent = "yes";
    };
    "gitcode.com" = {
      identityFile = "~/.ssh/id_ed25519.gitcode";
      addKeysToAgent = "yes";
    };
    "s.stelpolva.moe" = {
      "ProxyCommand" = "${lib.getExe pkgs.cloudflared} access ssh --hostname %h";
    };
  };

  tessera.settings.outputs.eDP-1.scale = 1.5;

  xresources.properties = {
    "Xft.dpi" = 144;
  };

  funkcia.hm.agents.md.text = lib.mkAfter (builtins.readFile ./assets/AGENTS.md);
}
