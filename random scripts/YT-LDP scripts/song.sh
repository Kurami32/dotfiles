#!/bin/bash

# Download the audio and thumbnail
yt-dlp -x --audio-format best --audio-quality 0 --write-thumbnail "$1"

# Find the actual files
thumbnail_file=$(find . -maxdepth 1 -name "*.webp" -o -name "*.jpg" -o -name "*.png" | head -n 1)
audio_file=$(find . -maxdepth 1 -name "*.opus" | head -n 1)

# Extract base name without extension
base_name="${audio_file%.*}"

# Crop thumbnail to square
ffmpeg -i "$thumbnail_file" -vf "crop=min(iw\,ih):min(iw\,ih)" -update 1 "${base_name}_cover.jpg"

# Convert to M4A format which has better thumbnail support
ffmpeg -i "$audio_file" -i "${base_name}_cover.jpg" \
  -map 0 -map 1 -c:a aac -b:a 320k -c:v copy \
  -metadata:s:v title="Album cover" -metadata:s:v comment="Cover (Front)" \
  -disposition:v attached_pic \
  "${base_name}.m4a"

# Clean up temporary files
rm "$thumbnail_file" "${base_name}_cover.jpg" "$audio_file"

echo "Done! Created ${base_name}.m4a with embedded square thumbnail"
