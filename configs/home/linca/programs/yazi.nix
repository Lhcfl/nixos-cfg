{ pkgs, ... }:
{
  programs.yazi = {
    enable = true;
    theme = {
      flavor.dark = "everforest-medium";
    };

    settings = {
      mgr.show_hidden = true;
    };

    flavors = {
      everforest-medium = pkgs.nur.repos.Lhcfl.yazi-everforest-medium;
    };
  };
}
