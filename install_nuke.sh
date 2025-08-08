#!/bin/bash
set -e
# Short-circuit if Nuke already exists (prevents any prompt)
for d in /usr/local/Nuke /Nuke* /usr/local/Nuke*; do
  if [ -d "$d" ] && find "$d" -maxdepth 2 -type f -executable -name "Nuke*" | grep -q .; then
    echo "Nuke already present at $d, skipping installer."
    exit 0
  fi
done

echo "=== CHECKING INSTALLATION ==="

# Kiểm tra file Nuke trong /bin
if [ -d "/bin" ]; then
    echo "Checking /bin for Nuke executable..."
    for file in /bin/*; do
        if [ -x "$file" ] && [ -f "$file" ]; then
            filename=$(basename "$file")
            if [[ "$filename" == *"[nN]uke"* ]]; then
                NUKE_EXECUTABLE="$file"
                NUKE_DIR="/"
                echo "✓ Found Nuke executable in /bin: $NUKE_EXECUTABLE"
                break
            fi
        fi
    done
fi

# Nếu không tìm thấy trong /bin, thử các vị trí khác
if [ -z "$NUKE_EXECUTABLE" ]; then
    # Kiểm tra các vị trí cài đặt cụ thể
    if [ -d "/usr/local/Nuke" ]; then
        NUKE_DIR="/usr/local/Nuke"
        echo "✓ Found Nuke at: $NUKE_DIR"
    elif [ -d "/Nuke14.0v2" ]; then
        NUKE_DIR="/Nuke14.0v2"
        echo "✓ Found Nuke at: $NUKE_DIR"
    fi

    # Tìm executable trong thư mục đã tìm thấy
    if [ -n "$NUKE_DIR" ]; then
        echo "Searching for Nuke executable in $NUKE_DIR..."
        NUKE_EXECUTABLE=$(find "$NUKE_DIR" -type f -executable -name "*Nuke*" 2>/dev/null | sort | head -1)
    fi
fi

# Nếu vẫn không tìm thấy, tìm kiếm trong toàn bộ hệ thống
if [ -z "$NUKE_EXECUTABLE" ]; then
    echo "Searching system-wide for Nuke executable..."
    NUKE_EXECUTABLE=$(find / -path "/proc" -prune -o -type f -executable -name "*[nN]uke*" -print 2>/dev/null | sort | head -1)
    
    if [ -n "$NUKE_EXECUTABLE" ]; then
        NUKE_DIR=$(dirname "$NUKE_EXECUTABLE")
        echo "✓ Found Nuke executable: $NUKE_EXECUTABLE"
    else
        echo "✗ ERROR: Nuke executable not found anywhere!"
        echo "Listing contents of /bin:"
        find /bin -type f -executable | sort
        
        echo "Listing key directories:"
        find / -maxdepth 2 -type d 2>/dev/null | sort
        exit 1
    fi
fi

echo "✓ Installation completed successfully!"
echo "✓ Nuke directory: $NUKE_DIR"
echo "✓ Nuke executable: $NUKE_EXECUTABLE"