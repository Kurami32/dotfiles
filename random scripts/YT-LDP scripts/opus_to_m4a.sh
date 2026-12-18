#!/bin/bash

# Create output directory if it doesn't exist
mkdir -p "m4a_output"

# Convert all opus files in the current directory
for file in *.opus; do
    if [ -f "$file" ]; then
        # Get the base filename without extension
        filename=$(basename "$file" .opus)
        
        echo "Converting: $file"
        
        # Convert opus to m4a with metadata and artwork preservation
        ffmpeg -i "$file" \
               -c:a aac \
               -b:a 256k \
               -c:v copy \
               -movflags +faststart \
               -map_metadata 0 \
               -map 0 \
               -id3v2_version 3 \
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
