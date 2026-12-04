#!/usr/bin/env bash

meta="metadata.txt"
output=""
cover=""
input=""

show_help() {
  echo "Penggunaan: addmeta <input_video> [-m file_metadata] [-o output_video] [-c file_cover]"
  echo "Opsi:"
  echo "  -m <file>   File FFMETADATA1 atau daftar timestamp teks (default: metadata.txt)"
  echo "  -o <file>   Nama file video output (default: <input>_meta.<ext>)"
  echo "  -c <file>   File gambar cover/thumbnail eksternal (opsional)"
  echo "  -h          Tampilkan bantuan ini"
}

while [ "$#" -gt 0 ]; do
  OPTIND=1
  while getopts ":m:o:c:h" opt; do
    case "$opt" in
      m) meta="$OPTARG" ;;
      o) output="$OPTARG" ;;
      c) cover="$OPTARG" ;;
      h) show_help; exit 0 ;;
      :) echo "Error: Opsi -$OPTARG membutuhkan argumen."; exit 1 ;;
      \?) echo "Error: Opsi tidak dikenal -$OPTARG"; show_help; exit 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  if [ "$#" -gt 0 ]; then
    if [ -z "$input" ]; then
      input="$1"
      shift
    else
      echo "Error: Argumen berlebih '$1'. Hanya menerima satu file input."
      exit 1
    fi
  fi
done

if [ -z "$input" ]; then show_help; exit 1; fi
if [ ! -f "$input" ]; then echo "Error: File video '$input' tidak ditemukan."; exit 1; fi
if [ ! -f "$meta" ]; then echo "Error: File metadata '$meta' tidak ditemukan."; exit 1; fi

if [ -z "$output" ]; then
  output="${input%.*}_meta.${input##*.}"
fi

# Cek apakah baris pertama bukan ;FFMETADATA1 (hapus \r jika file dari Windows)
first_line=$(head -n 1 "$meta" | tr -d '\r')
tmp_meta=""

if [ "$first_line" != ";FFMETADATA1" ]; then
  tmp_meta=$(mktemp /tmp/addmeta_XXXXXX.txt)
  trap 'rm -f "$tmp_meta"' EXIT
  txt2meta "$meta" -v "$input" -o "$tmp_meta"
  meta="$tmp_meta"
fi

if [ -n "$cover" ]; then
  if [ ! -f "$cover" ]; then echo "Error: File cover '$cover' tidak ditemukan."; exit 1; fi
  ffmpeg -i "$input" -i "$meta" -i "$cover" \
    -map 0 -map -0:v:1 -map 2 \
    -map_metadata 1 -c copy \
    -disposition:v:1 attached_pic "$output"
else
  v_count=$(ffprobe -v error -select_streams v -show_entries stream=index -of csv=p=0 "$input" | wc -l)
  if [ "$v_count" -gt 1 ]; then
    ffmpeg -i "$input" -i "$meta" -map 0 -map_metadata 1 -c copy -disposition:v:1 attached_pic "$output"
  else
    ffmpeg -i "$input" -i "$meta" -map 0 -map_metadata 1 -c copy "$output"
  fi
fi