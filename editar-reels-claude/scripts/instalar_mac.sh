#!/bin/bash
# Prepara un Mac para la skill, paso a paso. Pensado para que lo ejecute Claude con permiso de la persona.
#
#   bash instalar_mac.sh estado                   → qué hay, qué falta y datos guardados (no cambia nada)
#   bash instalar_mac.sh guardar <clave> <valor>  → recuerda un dato (nombre, carpeta, tutorial)
#   bash instalar_mac.sh 1|2|3|4|5                → instala UN paso (se puede repetir sin problema)
#
# Todo queda en ~/.editar-reels. No usa sudo, no pide contraseña, no toca .zshrc ni otros programas.
# Las versiones están fijadas y las descargas directas se comprueban con su SHA-256.
set -euo pipefail

SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
CASA="$HOME/.editar-reels"
BIN="$CASA/bin"; VENV="$CASA/python"; NODE="$CASA/node"; DEPS="$CASA/deps"; MODELOS="$CASA/models"
DATOS="$CASA/estado.txt"; ENTORNO="$CASA/entorno.sh"
MODELO="$MODELOS/rvm_resnet50_fp32.torchscript"

UV_V=0.14.0; NODE_V=24.24.0; HF_V=0.8.174
FF=https://ffmpeg.martin-riedl.de/download/macos
case "$(uname -m)" in
  arm64)
    UV_ARQ=aarch64; UV_SHA=9f29a3f22aff771cb5695eb5e3f77e359177e6d09ea0278b0aa3928ec6b63fb1
    NODE_ARQ=arm64; NODE_SHA=a729e07b7a04780eaf657544ab0a6d6c25a64a06f835cbc4caf50d9fe4126e14
    FF_DIR=arm64/1795207104_9.1
    FFMPEG_SHA=1f66e9a690a7f1c9e60b012379f8869c11818d1797f45b21dbb2f2564ba61ae1
    FFPROBE_SHA=6ef2df5f575042923a28537ab37adf936f28bf3e7b85de23a1447ed447ec1dbd
    # torch 2.7.1: las versiones muy nuevas ya no abren el modelo de recorte (torch.jit.load)
    PAQUETES="torch==2.7.1 openai-whisper==20250625 numpy>=1.26 pillow>=10.0" ;;
  *)
    UV_ARQ=x86_64; UV_SHA=07fdb9ee2c47f75a690aa112499a47795d16f4d4c6003e1fb039d129a7f75f45
    NODE_ARQ=x64; NODE_SHA=584e8ea7a28ae61bd74d550c23883026b6febf7c0def35588a0ff62128875272
    FF_DIR=amd64/1795212433_9.1
    FFMPEG_SHA=35b3d82cccc2c1d644d49d15f5e57eb913a08ef68f798042c90eecec62c51f1e
    FFPROBE_SHA=41ca7b7cba7992e33f1da3f1bf54db8ec103a4d387b1bfac3162062e8b1074ad
    # Mac con Intel: la última versión de PyTorch publicada para ellos es la 2.2.2, que necesita numpy 1
    PAQUETES="torch==2.2.2 openai-whisper==20250625 numpy==1.26.4 numba==0.60.0 pillow>=10.0" ;;
esac

falla() { echo "ERROR: $*" >&2; exit 1; }

bajar() { # url destino sha256
  curl -fL --retry 3 --connect-timeout 20 -sS -o "$2.part" "$1" || falla "no se pudo descargar $1 (¿hay internet?)"
  echo "$3  $2.part" | shasum -a 256 -c - >/dev/null 2>&1 || { rm -f "$2.part"; falla "la descarga de $1 no coincide con la esperada; no se instala"; }
  mv "$2.part" "$2"
}

entorno() {
  mkdir -p "$CASA"
  cat > "$ENTORNO" <<'FIN'
# Lo crea instalar_mac.sh. Uso: source "$HOME/.editar-reels/entorno.sh"
export EDITAR_REELS_CASA="$HOME/.editar-reels"
export REELS_MODELO="$EDITAR_REELS_CASA/models/rvm_resnet50_fp32.torchscript"
export NODE_PATH="$EDITAR_REELS_CASA/deps/node_modules"
export PYTHONDONTWRITEBYTECODE=1
export PATH="$EDITAR_REELS_CASA/python/bin:$EDITAR_REELS_CASA/bin:$EDITAR_REELS_CASA/deps/node_modules/.bin:$EDITAR_REELS_CASA/node/bin:$PATH"
FIN
}

ok1() { [ -x "$VENV/bin/python" ] && "$VENV/bin/python" -c 'import sys; sys.exit(sys.version_info < (3, 10))' 2>/dev/null; }
ok2() { "$BIN/ffmpeg" -version >/dev/null 2>&1 && "$BIN/ffprobe" -version >/dev/null 2>&1; }
ok3() { ok1 && "$VENV/bin/python" -c 'import torch, whisper, numpy, PIL; torch.jit.load' >/dev/null 2>&1; }
ok4() { "$NODE/bin/node" --version >/dev/null 2>&1 && [ -d "$DEPS/node_modules/puppeteer-core" ] && [ -x "$DEPS/node_modules/.bin/hyperframes" ]; }
ok5() { [ -s "$MODELO" ] && [ -s "$HOME/.cache/whisper/large-v3-turbo.pt" ]; }
chrome() { [ -d "/Applications/Google Chrome.app" ] || [ -d "/Applications/Microsoft Edge.app" ]; }

estado() {
  local faltan="" n
  linea() { if "$1"; then echo "  [hecho] $2"; else echo "  [falta] $2"; faltan="$faltan $3"; fi; }
  echo "Mac: macOS $(sw_vers -productVersion) · $(uname -m) · $(sysctl -n machdep.cpu.brand_string) · $(df -g "$HOME" | awk 'NR==2{print $4}') GB libres"
  linea ok1 "paso 1 · Python" 1
  linea ok2 "paso 2 · ffmpeg" 2
  linea ok3 "paso 3 · transcripción y recorte (PyTorch, Whisper)" 3
  linea ok4 "paso 4 · gráficos y música (Node, HyperFrames)" 4
  linea ok5 "paso 5 · modelos de voz y de recorte" 5
  linea chrome "Google Chrome o Edge (lo descarga la persona)" chrome
  echo "faltan:${faltan:- nada}"
  echo "datos guardados:"; if [ -f "$DATOS" ]; then sed 's/^/  /' "$DATOS"; else echo "  (ninguno: es la primera vez)"; fi
}

guardar() {
  case "$1" in nombre|carpeta|tutorial) ;; *) falla "clave no válida: $1 (nombre, carpeta o tutorial)";; esac
  mkdir -p "$CASA"; touch "$DATOS"
  { grep -v "^$1=" "$DATOS" || true; printf '%s=%s\n' "$1" "$(printf '%s' "$2" | tr '\n' ' ')"; } > "$DATOS.tmp"
  mv "$DATOS.tmp" "$DATOS"; echo "guardado: $1"
}

paso() {
  entorno; mkdir -p "$BIN" "$MODELOS"
  TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
  case "$1" in
    1) ok1 && { echo "paso 1: ya estaba"; return; }
       bajar "https://github.com/astral-sh/uv/releases/download/$UV_V/uv-$UV_ARQ-apple-darwin.tar.gz" "$TMP/uv.tgz" "$UV_SHA"
       tar -xzf "$TMP/uv.tgz" -C "$TMP"; cp "$TMP/uv-$UV_ARQ-apple-darwin/uv" "$BIN/uv"
       UV_PYTHON_INSTALL_DIR="$CASA/python-base" "$BIN/uv" venv --no-config --clear --managed-python --python 3.12 "$VENV"
       ok1 || falla "Python no arranca" ;;
    2) ok2 && { echo "paso 2: ya estaba"; return; }
       bajar "$FF/$FF_DIR/ffmpeg.zip" "$TMP/ffmpeg.zip" "$FFMPEG_SHA"
       bajar "$FF/$FF_DIR/ffprobe.zip" "$TMP/ffprobe.zip" "$FFPROBE_SHA"
       unzip -qo "$TMP/ffmpeg.zip" ffmpeg -d "$BIN"; unzip -qo "$TMP/ffprobe.zip" ffprobe -d "$BIN"; chmod +x "$BIN/ffmpeg" "$BIN/ffprobe"
       ok2 || falla "ffmpeg no arranca" ;;
    3) ok3 && { echo "paso 3: ya estaba"; return; }
       ok1 || falla "antes hace falta el paso 1"
       set -f; "$BIN/uv" pip install --no-config --python "$VENV/bin/python" $PAQUETES; set +f
       ok3 || falla "PyTorch o Whisper no arrancan" ;;
    4) ok4 && { echo "paso 4: ya estaba"; return; }
       bajar "https://nodejs.org/dist/v$NODE_V/node-v$NODE_V-darwin-$NODE_ARQ.tar.gz" "$TMP/node.tgz" "$NODE_SHA"
       rm -rf "$NODE"; mkdir -p "$NODE" "$DEPS"; tar -xzf "$TMP/node.tgz" -C "$NODE" --strip-components 1
       cp "$SCRIPTS/package.json" "$SCRIPTS/package-lock.json" "$DEPS/"
       (cd "$DEPS" && PATH="$NODE/bin:$PATH" && npm ci --no-audit --no-fund && npm install --no-audit --no-fund --save-exact "hyperframes@$HF_V")
       ok4 || falla "Node o HyperFrames no arrancan" ;;
    5) ok3 || falla "antes hace falta el paso 3"
       [ -s "$MODELO" ] || bajar "https://github.com/PeterL1n/RobustVideoMatting/releases/download/v1.0.0/rvm_resnet50_fp32.torchscript" "$MODELO" 072adec3c75a1af773ec35d8b595612f8e3472b7a4b8a210684432b493376852
       "$VENV/bin/python" - <<'PY'
import os, whisper
# Descarga (y comprueba) el modelo de voz sin cargarlo en memoria
whisper._download(whisper._MODELS["turbo"], os.path.expanduser("~/.cache/whisper"), False)
PY
       ok5 || falla "faltan los modelos" ;;
    *) falla "paso desconocido: $1" ;;
  esac
  echo "paso $1: hecho"
}

[ "$(uname -s)" = Darwin ] || falla "este instalador es solo para Mac"
case "${1:-estado}" in
  estado) estado ;;
  guardar) [ $# -eq 3 ] || falla "uso: guardar <clave> <valor>"; guardar "$2" "$3" ;;
  *) paso "$1" ;;
esac
