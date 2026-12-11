# NEXUS // RTX 5090 FE Plasma 6 Widget

A frameless KDE Plasma 6 desktop widget featuring an **NVIDIA GeForce RTX 5090 Founders Edition** centerpiece with live **VRAM**, **GPU Process Count**, **Power Draw**, and dynamic **Smolder → Smoke → Fire → Blazing Fire** particle effects driven by GPU power load.

## Features
- **Frameless Desktop Overlay**: Floating RTX 5090 FE render with outlined telemetry readouts (no box or border).
- **Live NVIDIA Telemetry** (`nvidia-smi` + `nvidia-smi pmon`):
  - **VRAM**: Used / Total (GB) + segmented meter bar
  - **PROCS**: Active GPU process count & compute process count
  - **POWER**: Live wattage / TDP limit + segmented meter bar
  - **Temperature**: Live GPU temp (`°C`)
- **Dynamic Thermal / Load Effects**:
  - `IDLE` (`< 15%` TDP)
  - `SMOLDER` (`15–35%` TDP) — warm underglow, heat wisps, rising embers
  - `SMOKE` (`35–60%` TDP) — rising smoke plumes and sparks
  - `FIRE` (`60–85%` TDP) — flickering additive flame tongues and sparks
  - `BLAZING` (`≥ 85%` TDP) — intense white-hot / orange / crimson flames
  - Click the **5090 FE** or **PROCS** counter to view active GPU processes (with PID, type, and VRAM usage) and kill any process directly.
  - Click the top-right temperature readout to cycle through fire preview stages (`SMOLDER` → `SMOKE` → `FIRE` → `BLAZING` → live telemetry).

## Installation

Requires KDE Plasma 6 (`kpackagetool6`) and `nvidia-smi`.

```bash
./install.sh
```

Then right-click your Plasma desktop → **Add or Manage Widgets** → search for **NEXUS // Nvidia GPU & RAM HUD**.
