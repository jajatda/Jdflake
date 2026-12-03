#!/usr/bin/env bash

input=""
output="metadata.txt"
last_duration=600

show_help() {
  echo "Penggunaan: txt2meta <file_timestamp.txt> [-o output.txt] [-d durasi_akhir_detik]"
  echo "Opsi:"
  echo "  -o <file>    Nama file metadata output (default: metadata.txt)"
  echo "  -d <detik>   Estimasi durasi chapter terakhir dalam detik (default: 600)"
  echo "  -h           Tampilkan bantuan ini"
}

while [ "$#" -gt 0 ]; do
  OPTIND=1
  while getopts ":o:d:h" opt; do
    case "$opt" in
      o) output="$OPTARG" ;;
      d) last_duration="$OPTARG" ;;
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
if [ ! -f "$input" ]; then echo "Error: File '$input' tidak ditemukan."; exit 1; fi

awk -v last_ms="$((last_duration * 1000))" '
BEGIN {
  print ";FFMETADATA1"
  count = 0
}
{
  # Hapus karakter carriage return (\r) jika file berasal dari Windows/clipboard
  gsub(/\r/, "", $0)

  # Cocokkan pola baris: [HH:]MM:SS - Judul
  if (match($0, /^[[:space:]]*([0-9]{1,2}:)?[0-9]{1,2}:[0-9]{2}[[:space:]]*-[[:space:]]*.+/)) {
    sep = index($0, "-")
    ts = substr($0, 1, sep - 1)
    title = substr($0, sep + 1)

    # Trim spasi awal/akhir
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", ts)
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", title)

    # Escape karakter khusus FFMETADATA1 (=, ;, #, \, newline)
    gsub(/\\/, "\\\\", title)
    gsub(/=/, "\\=", title)
    gsub(/;/, "\\;", title)
    gsub(/#/, "\\#", title)

    n = split(ts, t, ":")
    if (n == 3) {
      ms = (t[1] * 3600 + t[2] * 60 + t[3]) * 1000
    } else {
      ms = (t[1] * 60 + t[2]) * 1000
    }

    if (count > 0) {
      print "END=" ms
      print "title=" prev_title
    }

    print ""
    print "[CHAPTER]"
    print "TIMEBASE=1/1000"
    print "START=" ms

    prev_title = title
    last_start = ms
    count++
  }
}
END {
  if (count > 0) {
    print "END=" (last_start + last_ms)
    print "title=" prev_title
  } else {
    print "Error: Tidak ditemukan baris timestamp valid (HH:MM:SS - Judul)." > "/dev/stderr"
    exit 1
  }
}' "$input" > "$output"

echo "Berhasil membuat '$output' dari '$input'."