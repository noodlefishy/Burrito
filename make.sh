#!/usr/bin/env bash

JDK_DIR="corretto-21.jdk"

set -e

echo "=== Starting ==="


ARCH_TYPE=$(uname -m)

if [ "$ARCH_TYPE" != "arm64" ] && [ "$ARCH_TYPE" != "aarch64" ]; then
    echo "wrong arch"
fi


OS_TYPE=$(uname -s | tr '[:upper:]' '[:lower:]')
if [ ! -d "$JDK_DIR" ]; then
    if [ "$OS_TYPE" = "darwin" ]; then
        echo "MacOS therefor downloading 'Amazon Corretto 21' (macOS aarch64)..."
        JDK_URL="https://corretto.aws/downloads/latest/amazon-corretto-21-aarch64-macos-jdk.tar.gz"
    elif [ "$OS_TYPE" = "linux" ]; then
        echo "Linux therefor downloading 'Amazon Corretto 21' (Linux aarch64)..."
        JDK_URL="https://corretto.aws/downloads/latest/amazon-corretto-21-aarch64-linux-jdk.tar.gz"
    else
        echo "Ish $OS_TYPE"
        exit 1
    fi

    echo "Downloading JDK from '$JDK_URL'"
    mkdir -p "$JDK_DIR"
    curl -L "$JDK_URL" | tar -xz -C "$JDK_DIR" --strip-components=1
fi


if [ "$OS_TYPE" = "darwin" ]; then # My bad for thinking ahead
    JDK_BIN="./$JDK_DIR/Contents/Home/bin"
    JDK_JMODS="./$JDK_DIR/Contents/Home/jmods"
else
    JDK_BIN="./$JDK_DIR/bin"
    JDK_JMODS="./$JDK_DIR/jmods"
fi


echo "=== Collecting JARS via Gradle ==="

gradle copyAllJars


echo "===  Patching ==="
TEMP_MOD="tmp/temp_module"
TEMP_CLASSES="tmp/temp_classes"
LOG_FILE="tmp/jdeps_error.log"

rm -rf tmp/
mkdir -p tmp/

LIBS_DIR="archives/jars"
JARS=$(find "$LIBS_DIR" -maxdepth 1 -name "*.jar")

for JAR_PATH in $JARS; do
    JAR_NAME=$(basename "$JAR_PATH")
    
    DESCRIBE_OUT=$("$JDK_BIN/jar" -d -f "$JAR_PATH" 2>&1 || true)
    
    if echo "$DESCRIBE_OUT" | grep -q "automatic"; then
        echo "Patching AUTOMATIC module '$JAR_NAME'"
        
        rm -rf "$TEMP_MOD" "$TEMP_CLASSES" "$LOG_FILE"
        mkdir -p "$TEMP_MOD" "$TEMP_CLASSES"
        
        set +e
        "$JDK_BIN/jdeps" \
            --ignore-missing-deps \
            --multi-release 21 \
            --generate-module-info "$TEMP_MOD" \
            --module-path "$LIBS_DIR" \
            "$JAR_PATH" > "$LOG_FILE" 2>&1
        JDEPS_STATUS=$?
        set -e
        
        if [ $JDEPS_STATUS -ne 0 ] || [ ! -d "$TEMP_MOD" ] || [ -z "$(ls -A "$TEMP_MOD")" ]; then
            echo "Warning: jdeps failed for '$JAR_NAME'. Error below:"
            cat "$LOG_FILE" || true
            continue
        fi
        
        MODULE_NAME=$(ls "$TEMP_MOD" | head -n 1)
        MODULE_INFO_PATH=$(find "$TEMP_MOD" -name "module-info.java" | head -n 1)
        
        if [ -z "$MODULE_INFO_PATH" ] || [ ! -f "$MODULE_INFO_PATH" ]; then
            echo "Warning: module-info.java not found in '$TEMP_MOD'. Skipping '$JAR_NAME'"
            continue
        fi
        
        set +e
        "$JDK_BIN/javac" \
            --patch-module "$MODULE_NAME"="$JAR_PATH" \
            --module-path "$LIBS_DIR" \
            -d "$TEMP_CLASSES" \
            "$MODULE_INFO_PATH" > "$LOG_FILE" 2>&1
        COMPILE_STATUS=$?
        set -e
        
        if [ $COMPILE_STATUS -ne 0 ]; then
            echo "Warning: Compilation failed for '$JAR_NAME'. Error trace:"
            cat "$LOG_FILE" || true
            continue
        fi
        
        "$JDK_BIN/jar" -uf "$JAR_PATH" -C "$TEMP_CLASSES" module-info.class
        echo "Patched: '$JAR_NAME'"
    fi
done

rm -rf tmp/

echo "=== Building Burrito ==="
OUTPUT_DIR="burrito-jre-embedded"
rm -rf "$OUTPUT_DIR"

"$JDK_BIN/jlink" \
  --module-path "$JDK_JMODS:$LIBS_DIR" \
  --add-modules java.base,java.logging,java.management,jdk.unsupported,jdk.crypto.ec,java.sql,java.net.http,ALL-MODULE-PATH \
  --output "$OUTPUT_DIR" \
  --strip-debug \
  --no-man-pages \
  --no-header-files \
  --compress=zip-6 \
  --release-info "add:IMPLEMENTOR=\"Burrito\":IMPLEMENTOR_VERSION=\"21\""

echo "Output: ./$OUTPUT_DIR"
echo "=== Verification ==="
"./$OUTPUT_DIR/bin/java" --list-modules | grep -E "kotlin|ktor|kotlinx|config" || true

echo "=== Generating args file for compilation ==="
CP_LIST=$(echo "$LIBS_DIR"/*.jar | tr ' ' ':')
cat << EOF > args
-cp $CP_LIST
EOF