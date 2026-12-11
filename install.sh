#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="org.kde.plasma.futuristgpu"
PKG_OUT="${SCRIPT_DIR}/futurist-nvidia-monitor.plasmoid"

echo "[1/3] Packaging ${PKG_OUT}..."
rm -f "${PKG_OUT}"
(
    cd "${SCRIPT_DIR}"
    zip -r -q "${PKG_OUT}" metadata.json contents
)

echo "[2/3] Installing/upgrading plasmoid '${PLUGIN_ID}'..."
if kpackagetool6 --type Plasma/Applet --show "${PLUGIN_ID}" >/dev/null 2>&1; then
    kpackagetool6 --type Plasma/Applet --upgrade "${SCRIPT_DIR}"
else
    kpackagetool6 --type Plasma/Applet --install "${SCRIPT_DIR}"
fi

echo "[3/3] Installed plugin details:"
kpackagetool6 --type Plasma/Applet --show "${PLUGIN_ID}"
