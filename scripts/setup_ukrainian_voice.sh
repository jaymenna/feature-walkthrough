#!/bin/bash
# Install the free Ukrainian voice Oleksa (Piper uk_UA-oleksa-high) on this machine. No account, no key.
# make_voice_clips.py runs this by itself the first time --voice oleksa is used. Safe to run again.
# Folder: $PIPER_HOME, default ~/piper. Piper is GPL-3.0 and is installed from PyPI, not copied here.
set -euo pipefail
DIR="${PIPER_HOME:-$HOME/piper}"
REL="https://huggingface.co/rhasspy/piper-voices/resolve/9642c3d66c983be64ac78d7c95eaa30aee17f638/uk/uk_UA/oleksa/high"
command -v python3 >/dev/null || { echo "python3 is missing. Install Python 3, then run this again."; exit 1; }
mkdir -p "$DIR/model"

if ! "$DIR/venv/bin/python" -c 'import piper, numpy, soundfile' 2>/dev/null; then
  echo "Installing Piper in $DIR"
  UV="$(command -v uv || true)"
  if [ -z "$UV" ]; then
    python3 -m venv "$DIR/uvenv"
    "$DIR/uvenv/bin/pip" install --quiet --disable-pip-version-check uv
    UV="$DIR/uvenv/bin/uv"
  fi
  [ -x "$DIR/venv/bin/python" ] || "$UV" venv --quiet --python 3.12 "$DIR/venv"
  "$UV" pip install --quiet --python "$DIR/venv/bin/python" piper-tts==1.8.0 soundfile==0.14.0 numpy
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
fetch uk_UA-oleksa-high.onnx e5524d8d6b3685abd6daa616edae22c782b1eaa1541c0e5922183cf5f2d155b7
fetch uk_UA-oleksa-high.onnx.json 296374263ad11d2c6c187a9e4cedf72a5b7ba3ddfc438da5eb8bf32fda3ede42
echo "The Oleksa voice is ready in $DIR"
