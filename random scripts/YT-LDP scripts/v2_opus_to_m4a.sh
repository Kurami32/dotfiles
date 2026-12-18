#!/bin/bash

# Create output directory if it doesn't exist
mkdir -p "m4a_output"

# Convert all opus files in the current directory
for file in *.opus; do
    if [ -f "$file" ]; then
        # Get the base filename without extension
        filename=$(basename "$file" .opus)
        
        echo "Converting: $file"
        
        # Extract metadata using ffprobe
        title=$(ffprobe -loglevel error -show_entries format_tags=title -of default=noprint_wrappers=1:nokey=1 "$file")
        artist=$(ffprobe -loglevel error -show_entries format_tags=artist -of default=noprint_wrappers=1:nokey=1 "$file")
        album=$(ffprobe -loglevel error -show_entries format_tags=album -of default=noprint_wrappers=1:nokey=1 "$file")
        date=$(ffprobe -loglevel error -show_entries format_tags=date -of default=noprint_wrappers=1:nokey=1 "$file")
        track=$(ffprobe -loglevel error -show_entries format_tags=track -of default=noprint_wrappers=1:nokey=1 "$file")
        genre=$(ffprobe -loglevel error -show_entries format_tags=genre -of default=noprint_wrappers=1:nokey=1 "$file")
        
        # Convert opus to m4a with explicit metadata
        ffmpeg -i "$file" \
               -c:a aac \
               -b:a 320k \
               -c:v copy \
               -movflags +faststart \
               -map 0 \
               -id3v2_version 3 \
               -metadata title="$title" \
               -metadata artist="$artist" \
               -metadata album="$album" \
               -metadata date="$date" \
               -metadata track="$track" \
               -metadata genre="$genre" \
               -metadata:s:v title="Album cover" \
               -metadata:s:v comment="Cover (front)" \
               -loglevel warning \
               "m4a_output/${filename}.m4a"
        
        # Check if conversion was successful
        if [ $? -eq 0 ]; then
            echo "Successfully converted: $file"
        else
            echo "Error converting: $file"
        fi
    fi
done

echo "Conversion complete. Files saved in m4a_output directory."
