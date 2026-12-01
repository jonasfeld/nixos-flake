{pkgs, ...}: let
  home-path = "/home/jonasfeld";
in {
  home.packages = with pkgs; [rom];
  programs = {
    nh = {
      enable = true;
      flake = "${home-path}/nixos";
    };
  };
}
