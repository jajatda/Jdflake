{ pkgs, ... }:

let
  txt2meta = pkgs.writeShellApplication {
    name = "txt2meta";
    runtimeInputs = [ pkgs.gawk pkgs.ffmpeg ];
    text = builtins.readFile ../scripts/txt2meta.sh;
  };
  
  addmeta = pkgs.writeShellApplication {
    name = "addmeta";
    runtimeInputs = [ pkgs.ffmpeg pkgs.coreutils txt2meta ];
    text = builtins.readFile ../scripts/addmeta.sh;
  };
in
{
  environment.systemPackages = [
    addmeta
    txt2meta
  ];
}