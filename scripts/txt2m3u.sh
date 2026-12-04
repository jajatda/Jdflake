#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<EOF
Usage: $(basename "$0") <video_file> <chapters.txt> [output.m3u]

Generate a chapter playlist (.m3u) for a single video without modifying the video.
Format chapters.txt yang didukung:
  HH:MM:SS - Judul Chapter
  MM:SS - Judul Chapter
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

if [[ "$#" -lt 2 || "$#" -gt 3 ]]; then
  usage >&2
  exit 1
fi

video_file="$1"
txt_file="$2"

if [[ ! -f "$video_file" ]]; then
  echo "Error: File video tidak ditemukan: $video_file" >&2
  exit 1
fi

if [[ ! -f "$txt_file" ]]; then
  echo "Error: File chapter tidak ditemukan: $txt_file" >&2
  exit 1
fi

video_dir="$(cd "$(dirname "$video_file")" && pwd)"
video_name="$(basename "$video_file")"
video_stem="${video_name%.*}"

if [[ "$#" -eq 3 ]]; then
  out_file="$3"
else
  out_file="${video_dir}/${video_stem}.m3u"
fi

out_dir="$(cd "$(dirname "$out_file")" && pwd)"
if [[ "$out_dir" == "$video_dir" ]]; then
  video_ref="$video_name"
elif command -v realpath >/dev/null 2>&1; then
  video_ref="$(realpath --relative-to="$out_dir" "${video_dir}/${video_name}")"
else
  video_ref="${video_dir}/${video_name}"
fi

# Ambil durasi total video (dibulatkan ke atas ke detik terdekat) menggunakan ffprobe jika tersedia.
total_sec=""
if command -v ffprobe >/dev/null 2>&1; then
  raw_dur="$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$video_file" 2>/dev/null || true)"
  if [[ -n "$raw_dur" ]]; then
    total_sec="$(awk -v d="$raw_dur" 'BEGIN { printf "%d", (d == int(d) ? d : int(d) + 1) }')"
  fi
fi

if [[ -z "$total_sec" ]]; then
  echo "Peringatan: ffprobe tidak tersedia/gagal membaca durasi; chapter terakhir akan memakai durasi -1 (sampai akhir video)." >&2
fi

starts=()
titles=()

while IFS= read -r raw_line || [[ -n "$raw_line" ]]; do
  # Bersihkan CR (\r), UTF-8 BOM, serta spasi di awal/akhir
  line="${raw_line%$'\r'}"
  line="${line#$'\xef\xbb\xbf'}"
  line="$(printf '%s' "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  [[ -z "$line" ]] && continue

  if [[ "$line" =~ ^([0-9]+):([0-9]{2}):([0-9]{2})[[:space:]]*-[[:space:]]*(.+)$ ]]; then
    h="${BASH_REMATCH[1]}"
    m="${BASH_REMATCH[2]}"
    s="${BASH_REMATCH[3]}"
    title="${BASH_REMATCH[4]}"
    sec=$((10#$h * 3600 + 10#$m * 60 + 10#$s))
  elif [[ "$line" =~ ^([0-9]+):([0-9]{2})[[:space:]]*-[[:space:]]*(.+)$ ]]; then
    m="${BASH_REMATCH[1]}"
    s="${BASH_REMATCH[2]}"
    title="${BASH_REMATCH[3]}"
    sec=$((10#$m * 60 + 10#$s))
  else
    echo "Error: Format baris tidak dikenali di '$txt_file': $line" >&2
    exit 1
  fi

  starts+=("$sec")
  titles+=("$title")
done < "$txt_file"

count="${#starts[@]}"
if [[ "$count" -eq 0 ]]; then
  echo "Error: Tidak ada chapter yang ditemukan di '$txt_file'." >&2
  exit 1
fi

{
  printf '#EXTM3U\n'
  for ((i = 0; i < count; i++)); do
    start="${starts[$i]}"
    title="${titles[$i]}"

    if ((i + 1 < count)); then
      stop="${starts[$((i + 1))]}"
      dur=$((stop - start))
      printf '#EXTINF:%d,%s\n' "$dur" "$title"
      printf '#EXTVLCOPT:start-time=%d\n' "$start"
      printf '#EXTVLCOPT:stop-time=%d\n' "$stop"
    else
      if [[ -n "$total_sec" ]] && ((total_sec >= start)); then
        dur=$((total_sec - start))
        printf '#EXTINF:%d,%s\n' "$dur" "$title"
        printf '#EXTVLCOPT:start-time=%d\n' "$start"
        printf '#EXTVLCOPT:stop-time=%d\n' "$total_sec"
      else
        printf '#EXTINF:-1,%s\n' "$title"
        printf '#EXTVLCOPT:start-time=%d\n' "$start"
      fi
    fi
    printf '%s\n' "$video_ref"
  done
} > "$out_file"

echo "Berhasil membuat playlist ($count chapter): $out_file"
