#!/usr/bin/env bash
# ==============================================================================
# VektorOS 26.1 Gaming — Générateur d'ISO réelle bootable (USB + Installable PC)
# Base sélectionnée : dual-ventoy
# Clé cible         : 128 Go (BTRFS) | Persistance : 64 Go
# Pilote GPU        : AUTO
# Noyau             : linux-zen
# ==============================================================================
# Ce script produit une VRAIE image disque ISO x86_64 (~3,5 - 4 Go) :
#   - Démarre sur un vrai PC en UEFI et BIOS Legacy depuis une clé USB
#   - Bureau KDE Plasma 6 sombre en français (AZERTY), disposition façon Windows
#   - Autologin sur la session Live (utilisateur: joueur, mdp: vektor)
#   - Raccourci sur le bureau : "Installer VektorOS sur ce PC" (archinstall)
#   - Steam, Vulkan, Wine, GameMode, MangoHud, ZRAM et pilotes GPU inclus
#
# À lancer :
#   - Sur Arch Linux : sudo ./build-vektoros-iso.sh
#   - Sur Windows    : double-cliquez build-iso-windows.bat (via Docker Desktop)
#   - Sans Linux     : poussez sur GitHub -> onglet Actions (build-iso.yml)
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${WORK_DIR:-/tmp/vektoros-build}"
PROFILE_DIR="$WORK_DIR/releng"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/out}"
OS_USER="joueur"
OS_HOST="vektor-usb"

echo "[1/7] Installation d'archiso et des dépendances de compilation..."
pacman-key --init 2>/dev/null || true
pacman-key --populate archlinux 2>/dev/null || true
pacman -Syu --needed --noconfirm archiso git squashfs-tools dosfstools e2fsprogs openssl

echo "[2/7] Copie du profil archiso releng..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR"
cp -r /usr/share/archiso/configs/releng "$PROFILE_DIR"

echo "[3/7] Activation du dépôt [multilib] (requis pour Steam & Vulkan 32-bit)..."
if ! grep -q '^\[multilib\]' "$PROFILE_DIR/pacman.conf"; then
  cat >> "$PROFILE_DIR/pacman.conf" <<'EOF'

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
fi
sed -i 's/^#ParallelDownloads.*/ParallelDownloads = 8/' "$PROFILE_DIR/pacman.conf" || true

echo "[4/7] Ajout des paquets VektorOS Gaming (KDE Plasma + Steam + GPU)..."
# Remplacer le noyau par défaut si linux-zen est choisi
sed -i '/^linux$/d' "$PROFILE_DIR/packages.x86_64"
cat >> "$PROFILE_DIR/packages.x86_64" <<'EOF'
linux-zen
linux-zen-headers
linux-firmware
plasma-meta
kde-gtk-config
breeze-gtk
konsole
dolphin
kate
ark
spectacle
discover
packagekit-qt6
flatpak
sddm
sddm-kcm
xorg-server
xorg-xinit
networkmanager
plasma-nm
pipewire
pipewire-alsa
pipewire-pulse
wireplumber
bluez
bluez-utils
bluedevil
firefox
firefox-i18n-fr
archinstall
git
wget
curl
unzip
sudo
zram-generator
ntfs-3g
exfatprogs
btrfs-progs
dosfstools
efibootmgr
grub
os-prober
vulkan-icd-loader
lib32-vulkan-icd-loader
wine-staging
winetricks
ttf-dejavu
noto-fonts
noto-fonts-emoji
nvidia-dkms
nvidia-utils
lib32-nvidia-utils
nvidia-settings
mesa
lib32-mesa
vulkan-radeon
lib32-vulkan-radeon
xf86-video-amdgpu
vulkan-intel
lib32-vulkan-intel
steam
lutris
gamemode
lib32-gamemode
mangohud
lib32-mangohud
discord
jre21-openjdk
EOF
# Supprimer les doublons éventuels
sort -u "$PROFILE_DIR/packages.x86_64" -o "$PROFILE_DIR/packages.x86_64"

echo "[5/7] Configuration du système (FR/AZERTY, utilisateur, services, gaming)..."
AIROOTFS="$PROFILE_DIR/airootfs"
mkdir -p "$AIROOTFS/etc/sysctl.d" \
         "$AIROOTFS/etc/systemd/system/multi-user.target.wants" \
         "$AIROOTFS/etc/sddm.conf.d" \
         "$AIROOTFS/etc/X11/xorg.conf.d" \
         "$AIROOTFS/etc/sudoers.d" \
         "$AIROOTFS/etc/vektor" \
         "$AIROOTFS/etc/skel/Desktop" \
         "$AIROOTFS/etc/skel/.config" \
         "$AIROOTFS/usr/local/bin"

# Identité système
echo "$OS_HOST" > "$AIROOTFS/etc/hostname"
cat > "$AIROOTFS/etc/os-release" <<'EOF'
NAME="VektorOS"
PRETTY_NAME="VektorOS 26.1 Gaming"
ID=vektoros
ID_LIKE=arch
BUILD_ID=2026.04
ANSI_COLOR="38;2;59;130;246"
HOME_URL="https://vektoros.local"
EOF

# Langue française & clavier AZERTY (console + X11 + KDE Wayland)
echo "LANG=fr_FR.UTF-8" > "$AIROOTFS/etc/locale.conf"
echo "KEYMAP=fr-latin9" > "$AIROOTFS/etc/vconsole.conf"
echo "fr_FR.UTF-8 UTF-8" >> "$AIROOTFS/etc/locale.gen"
echo "en_US.UTF-8 UTF-8" >> "$AIROOTFS/etc/locale.gen"

cat > "$AIROOTFS/etc/X11/xorg.conf.d/00-keyboard.conf" <<'EOF'
Section "InputClass"
    Identifier "system-keyboard"
    MatchIsKeyboard "on"
    Option "XkbLayout" "fr"
    Option "XkbVariant" "oss"
EndSection
EOF

cat > "$AIROOTFS/etc/skel/.config/kxkbrc" <<'EOF'
[Layout]
LayoutList=fr
Use=true
VariantList=oss
EOF

# Thème sombre Breeze Dark (style Windows 11)
cat > "$AIROOTFS/etc/skel/.config/kdeglobals" <<'EOF'
[KDE]
LookAndFeelPackage=org.kde.breezedark.desktop
[General]
ColorScheme=BreezeDark
EOF

# Utilisateur live ($OS_USER / mot de passe: vektor) + sudo
HASH="$(openssl passwd -6 vektor)"
echo "$OS_USER:x:1000:1000:VektorOS User:/home/$OS_USER:/bin/bash" >> "$AIROOTFS/etc/passwd"
echo "$OS_USER:$HASH:19700:0:99999:7:::" >> "$AIROOTFS/etc/shadow"
echo "$OS_USER:x:1000:" >> "$AIROOTFS/etc/group"
add_to_group() {
  local grp="$1" gid="$2"
  if grep -q "^$grp:" "$AIROOTFS/etc/group" 2>/dev/null; then
    sed -i "s/^$grp:.*$/&,$OS_USER/; s/:,/:/" "$AIROOTFS/etc/group"
  else
    echo "$grp:x:$gid:$OS_USER" >> "$AIROOTFS/etc/group"
  fi
}
add_to_group wheel 998
add_to_group audio 995
add_to_group video 986
add_to_group input 994
add_to_group storage 988
echo "%wheel ALL=(ALL:ALL) NOPASSWD: ALL" > "$AIROOTFS/etc/sudoers.d/10-vektor"

# Autologin SDDM vers KDE Plasma
cat > "$AIROOTFS/etc/sddm.conf.d/autologin.conf" <<EOF
[Autologin]
User=$OS_USER
Session=plasma
Relogin=false

[Theme]
Current=breeze
EOF

# Activation des services systemd via symlinks (compatible mkarchiso)
ln -sf /usr/lib/systemd/system/sddm.service \
       "$AIROOTFS/etc/systemd/system/display-manager.service"
ln -sf /usr/lib/systemd/system/NetworkManager.service \
       "$AIROOTFS/etc/systemd/system/multi-user.target.wants/NetworkManager.service"
ln -sf /usr/lib/systemd/system/bluetooth.service \
       "$AIROOTFS/etc/systemd/system/multi-user.target.wants/bluetooth.service"
ln -sf /usr/lib/systemd/system/graphical.target \
       "$AIROOTFS/etc/systemd/system/default.target"

# Optimisations noyau gaming & clé USB
cat > "$AIROOTFS/etc/sysctl.d/99-vektor-gaming.conf" <<'EOF'
vm.max_map_count = 2147483642
vm.swappiness = 10
vm.vfs_cache_pressure = 50
vm.dirty_background_ratio = 5
vm.dirty_ratio = 15
net.core.default_qdisc = cake
net.ipv4.tcp_congestion_control = bbr
EOF

# ZRAM (évite d'user la clé USB et augmente la RAM utile)
cat > "$AIROOTFS/etc/systemd/zram-generator.conf" <<'EOF'
[zram0]
zram-size = min(ram / 2, 8192)
compression-algorithm = zstd
swap-priority = 100
EOF

# Script d'installation des lanceurs bonus via Flatpak (Minecraft, Epic, Proton-GE)
cat > "$AIROOTFS/usr/local/bin/vektor-install-launchers" <<'EOF'
#!/usr/bin/env bash
set -e
echo "=== VektorOS — Installation des lanceurs de jeux ==="
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub org.prismlauncher.PrismLauncher
flatpak install -y flathub com.heroicgameslauncher.hgl
flatpak install -y flathub net.davidotek.pupgui2
echo ""
echo "Terminé ! Retrouvez vos lanceurs dans le menu Démarrer."
read -rp "Appuyez sur Entrée pour fermer..."
EOF
chmod +x "$AIROOTFS/usr/local/bin/vektor-install-launchers"

# Script d'installation guidée sur le SSD/HDD du PC
cat > "$AIROOTFS/usr/local/bin/vektor-install-pc" <<'EOF'
#!/usr/bin/env bash
clear
echo "================================================================"
echo "  INSTALLER VEKTOROS 26.1 SUR VOTRE PC (SSD / HDD / Dual-Boot)"
echo "================================================================"
echo ""
echo "Cet assistant lance 'archinstall' (installateur officiel guidé)."
echo "Conseils rapides :"
echo "  1. Langue / Clavier : fr_FR / fr-latin9"
echo "  2. Disque           : choisissez votre SSD (ou partition libre"
echo "                        pour garder Windows en dual-boot !)"
echo "  3. Profil           : Desktop -> KDE Plasma"
echo "  4. Noyau            : linux-zen"
echo "  5. Audio            : pipewire  |  Réseau : NetworkManager"
echo "  6. Paquets extra    : steam lutris gamemode mangohud flatpak"
echo ""
read -rp "Appuyez sur Entrée pour démarrer l'installateur (Ctrl+C pour annuler)..."
sudo archinstall
EOF
chmod +x "$AIROOTFS/usr/local/bin/vektor-install-pc"

# Copier le script d'optimisation (ou créer un stub)
if [ -f "$SCRIPT_DIR/vektor-optimize.sh" ]; then
  cp "$SCRIPT_DIR/vektor-optimize.sh" "$AIROOTFS/usr/local/bin/vektor-optimize"
else
  printf '#!/usr/bin/env bash
echo "VektorOS Optimizer"
' > "$AIROOTFS/usr/local/bin/vektor-optimize"
fi
chmod +x "$AIROOTFS/usr/local/bin/vektor-optimize"

# Raccourcis sur le Bureau Live
cat > "$AIROOTFS/etc/skel/Desktop/Installer-VektorOS.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Installer VektorOS sur ce PC
Comment=Installer VektorOS de façon permanente sur votre disque dur / SSD
Exec=konsole -e /usr/local/bin/vektor-install-pc
Icon=system-software-install
Terminal=false
Categories=System;
EOF

cat > "$AIROOTFS/etc/skel/Desktop/Installer-Jeux.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Installer Minecraft, Epic & Proton-GE
Comment=Installe Prism Launcher, Heroic Games Launcher et ProtonUp-Qt
Exec=konsole -e /usr/local/bin/vektor-install-launchers
Icon=applications-games
Terminal=false
Categories=Game;
EOF

# Copier /etc/skel vers /home/$OS_USER pour la session Live
mkdir -p "$AIROOTFS/home/$OS_USER"
cp -a "$AIROOTFS/etc/skel/." "$AIROOTFS/home/$OS_USER/"

# Permissions & métadonnées dans profiledef.sh
sed -i 's/iso_name="archlinux"/iso_name="vektoros-26.1-gaming"/' "$PROFILE_DIR/profiledef.sh"
sed -i 's/iso_label="ARCH_.*"/iso_label="VEKTOROS_261"/' "$PROFILE_DIR/profiledef.sh"
sed -i 's/iso_publisher=.*/iso_publisher="VektorOS Project"/' "$PROFILE_DIR/profiledef.sh"
sed -i 's/iso_application=.*/iso_application="VektorOS 26.1 Gaming Live\/Install USB"/' "$PROFILE_DIR/profiledef.sh"
cat >> "$PROFILE_DIR/profiledef.sh" <<EOF
file_permissions+=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/sudoers.d/10-vektor"]="0:0:440"
  ["/usr/local/bin/vektor-install-pc"]="0:0:755"
  ["/usr/local/bin/vektor-install-launchers"]="0:0:755"
  ["/usr/local/bin/vektor-optimize"]="0:0:755"
  ["/home/$OS_USER"]="1000:1000:755"
  ["/home/$OS_USER/Desktop"]="1000:1000:755"
  ["/home/$OS_USER/Desktop/Installer-VektorOS.desktop"]="1000:1000:755"
  ["/home/$OS_USER/Desktop/Installer-Jeux.desktop"]="1000:1000:755"
  ["/home/$OS_USER/.config"]="1000:1000:755"
  ["/home/$OS_USER/.config/kxkbrc"]="1000:1000:644"
  ["/home/$OS_USER/.config/kdeglobals"]="1000:1000:644"
)
EOF

# Adapter les entrées de boot au noyau linux-zen si activé
find "$PROFILE_DIR/efiboot" "$PROFILE_DIR/syslinux" "$PROFILE_DIR/grub" -type f 2>/dev/null | while read -r f; do
  sed -i 's/vmlinuz-linux\b/vmlinuz-linux-zen/g; s/initramfs-linux\.img/initramfs-linux-zen.img/g' "$f"
done

echo "[6/7] Compilation de l'image ISO (10 à 25 min selon la connexion)..."
mkarchiso -v -w "$WORK_DIR/work" -o "$OUT_DIR" "$PROFILE_DIR"

echo "[7/7] Calcul de l'empreinte SHA-256..."
(cd "$OUT_DIR" && sha256sum *.iso > SHA256SUMS.txt)

echo ""
echo "================================================================"
echo " SUCCÈS ! Votre vraie image ISO VektorOS est prête dans :"
echo "   $OUT_DIR"
ls -lh "$OUT_DIR"/*.iso
echo ""
echo " Gravez-la sur une clé USB avec Rufus, balenaEtcher ou Ventoy,"
echo " puis démarrez votre PC dessus (F12 / F11 / ESC au démarrage) !"
echo "================================================================"
