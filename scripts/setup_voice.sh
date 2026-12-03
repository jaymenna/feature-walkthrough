#!/bin/bash
# Install the free Eric voice (Kokoro am_eric) on this machine. No account, no key.
# make_voice_clips.py runs this by itself the first time. Safe to run again.
# Folder: $KOKORO_HOME, default ~/kokoro (the same folder as the team setup page).
set -euo pipefail
DIR="${KOKORO_HOME:-$HOME/kokoro}"
REL="https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0"
command -v python3 >/dev/null || { echo "python3 is missing. Install Python 3, then run this again."; exit 1; }
mkdir -p "$DIR/model"

if ! "$DIR/venv/bin/python" -c 'import kokoro_onnx, soundfile' 2>/dev/null; then
  echo "Installing Kokoro in $DIR"
  UV="$(command -v uv || true)"
  if [ -z "$UV" ]; then
    python3 -m venv "$DIR/uvenv"
    "$DIR/uvenv/bin/pip" install --quiet --disable-pip-version-check uv
    UV="$DIR/uvenv/bin/uv"
  fi
  [ -x "$DIR/venv/bin/python" ] || "$UV" venv --quiet --python 3.12 "$DIR/venv"
  "$UV" pip install --quiet --python "$DIR/venv/bin/python" kokoro-onnx==0.6.1 soundfile==0.14.0
fi

sha() { if command -v shasum >/dev/null; then shasum -a 256 "$1"; else sha256sum "$1"; fi | cut -d' ' -f1; }
fetch() {  # name, sha256
  local to="$DIR/model/$1"
  if [ -f "$to" ] && [ "$(sha "$to")" = "$2" ]; then return; fi
  echo "Downloading $1"
  curl -fL --progress-bar -o "$to.part" "$REL/$1"
  [ "$(sha "$to.part")" = "$2" ] || { echo "$1 does not match its checksum. Run this again."; exit 1; }
  mv "$to.part" "$to"
}
fetch kokoro-v1.0.onnx 7d5df8ecf7d4b1878015a32686053fd0eebe2bc377234608764cc0ef3636a6c5
fetch voices-v1.0.bin bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d
echo "The Eric voice is ready in $DIR"
