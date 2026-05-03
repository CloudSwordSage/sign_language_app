#!/usr/bin/env sh
set -eu

MODEL_URL="https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OUTPUT_DIR="$ROOT_DIR/assets/models"
OUTPUT_FILE="$OUTPUT_DIR/gesture_recognizer.task"

mkdir -p "$OUTPUT_DIR"

if command -v curl >/dev/null 2>&1; then
  curl -fL "$MODEL_URL" -o "$OUTPUT_FILE"
elif command -v wget >/dev/null 2>&1; then
  wget -O "$OUTPUT_FILE" "$MODEL_URL"
else
  echo "Error: curl or wget is required." >&2
  exit 1
fi

echo "Model downloaded to $OUTPUT_FILE"
