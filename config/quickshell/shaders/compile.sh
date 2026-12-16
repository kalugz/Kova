#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QSB="$(command -v qsb || true)"
if [[ -z "$QSB" && -x /usr/lib/qt6/bin/qsb ]]; then
    QSB="/usr/lib/qt6/bin/qsb"
fi

if [[ -z "$QSB" ]]; then
    echo "Error: Qt6 qsb shader compiler not found (install qt6-shadertools)." >&2
    exit 1
fi

for SHADER in vitrum_glass.frag vitrum_refract.frag; do
    if [[ -f "$DIR/$SHADER" ]]; then
        "$QSB" --glsl "150,300 es,330" --hlsl 50 --msl 12 \
            -o "$DIR/${SHADER}.qsb" "$DIR/$SHADER"
        echo "==> Compiled $DIR/${SHADER}.qsb"
    fi
done
