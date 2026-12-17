#!/usr/bin/env bash
# ==============================================================================
# flash-usb-linux-mac.sh — Graver vektoros-core-x86_64.img ou une .iso sur USB
# Usage : sudo ./flash-usb-linux-mac.sh <image.img|image.iso> /dev/sdX
# ==============================================================================
set -euo pipefail

IMG="${1:-}"
DEV="${2:-}"

if [ -z "$IMG" ] || [ -z "$DEV" ]; then
  echo "Usage : sudo $0 <fichier.img|fichier.iso> <peripherique_usb>"
  echo ""
  echo "Disques détectés :"
  lsblk -d -o NAME,SIZE,MODEL,TRAN 2>/dev/null || diskutil list
  exit 1
fi

if [ ! -f "$IMG" ]; then
  echo "[ERREUR] Fichier introuvable : $IMG"
  exit 1
fi

echo "ATTENTION : TOUTES les données de $DEV seront EFFACÉES !"
echo "Image : $IMG ($(du -h "$IMG" | cut -f1))"
echo "Cible : $DEV"
read -rp "Tapez OUI en majuscules pour continuer : " CONFIRM
if [ "$CONFIRM" != "OUI" ]; then
  echo "Annulé."
  exit 0
fi

# Démonter les partitions montées
umount "${DEV}"* 2>/dev/null || true

echo "Écriture en cours..."
dd if="$IMG" of="$DEV" bs=4M status=progress conv=fsync
sync
echo "[OK] Clé USB prête ! Redémarrez le PC et ouvrez le Boot Menu (F12/F11/ESC)."
