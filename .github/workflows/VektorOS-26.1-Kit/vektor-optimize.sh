#!/usr/bin/env bash
# ==============================================================================
# vektor-optimize.sh — Optimiseur Gaming & Clé USB pour VektorOS
# Usage : sudo ./vektor-optimize.sh [--gamemode | --balanced]
# ==============================================================================

set -euo pipefail
MODE="${1:---gamemode}"

echo ">> VektorOS Optimizer — Profil : $MODE"

GOV=$([ "$MODE" = "--gamemode" ] && echo "performance" || echo "schedutil")
for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [ -f "$cpu" ] && echo "$GOV" | sudo tee "$cpu" >/dev/null || true
done
echo "   [OK] Gouverneur CPU -> $GOV"

for dev in /sys/block/sd*/queue/scheduler /sys/block/nvme*/queue/scheduler; do
  if [ -f "$dev" ]; then
    if [[ "$dev" == *"nvme"* ]]; then
      echo "none" | sudo tee "$dev" >/dev/null 2>&1 || true
    else
      echo "mq-deadline" | sudo tee "$dev" >/dev/null 2>&1 || true
    fi
  fi
done
echo "   [OK] Ordonnanceur disque USB/NVMe ajusté"

sudo sysctl -w vm.max_map_count=2147483642 >/dev/null
sudo sysctl -w vm.swappiness=10 >/dev/null
sudo sysctl -w net.ipv4.tcp_congestion_control=bbr >/dev/null 2>&1 || true
echo "   [OK] vm.max_map_count, swappiness=10 et TCP BBR appliqués"

if command -v zramctl >/dev/null 2>&1; then
  echo "   [INFO] État ZRAM :"
  zramctl || true
fi
echo "Optimisation terminée !"
