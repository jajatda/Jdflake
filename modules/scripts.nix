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

  txt2m3u = pkgs.writeShellApplication {
    name = "txt2m3u";
    runtimeInputs = [ pkgs.ffmpeg pkgs.gawk pkgs.gnused pkgs.coreutils ];
    text = builtins.readFile ../scripts/txt2m3u.sh;
  };
in
{
  environment.systemPackages = [
    addmeta
    txt2meta
    txt2m3u
  ];
}