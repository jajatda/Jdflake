{ pkgs, ... }:

let
  addmeta = pkgs.writeShellApplication {
    name = "addmeta";
    runtimeInputs = [ pkgs.ffmpeg ];
    text = builtins.readFile ../scripts/addmeta.sh;
  };

  txt2meta = pkgs.writeShellApplication {
    name = "txt2meta";
    runtimeInputs = [ pkgs.gawk ];
    text = builtins.readFile ../scripts/txt2meta.sh;
  };
in
{
  environment.systemPackages = [
    addmeta
    txt2meta
  ];
}