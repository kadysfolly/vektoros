# Installer & démarrer VektorOS sur votre VRAI PC (USB ou SSD)

Vous disposez de **deux vraies éditions** de VektorOS, selon votre besoin :

| Édition | Taille | Démarre sur vrai PC ? | Lance Steam / GTA V / Fortnite ? |
| --- | --- | --- | --- |
| **VektorOS Core 1.0** (`.img` / `.iso`) | **36 Mo / 2,9 Mo** (téléchargeable tout de suite !) | ✅ **OUI** (BIOS + UEFI x86_64) | ❌ Noyau autonome léger (shell, bureau texte, CPUID, horloge, mini-jeu) |
| **VektorOS 26.1 Gaming** (`.iso`) | **~3,8 Go** (générée en 1 clic via GitHub Actions ou Docker) | ✅ **OUI** (Live USB **et** installable sur SSD) | ✅ Steam, Minecraft, MotoGP 26, GTA V Solo (+ Windows To Go pour Fortnite / GTA Online) |

> **Pourquoi l'ISO Gaming de 3,8 Go n'est-elle pas téléchargée directement depuis cette page web ?**
> Parce qu'un vrai OS capable de lancer des jeux 3D contient le noyau Linux, KDE Plasma,
> les pilotes NVIDIA/AMD/Intel, Mesa, Vulkan, Wine et Steam (~3,8 Go de paquets officiels),
> impossibles à embarquer dans une page web de 2 Mo. Les scripts fournis compilent cette
> vraie ISO automatiquement et gratuitement.

---

## PARTIE A — Démarrer `VektorOS Core 1.0` tout de suite sur votre PC

1. Dans l'application **Vektor ISO Studio**, téléchargez :
   - `vektoros-core-x86_64.img` (36 Mo) — **recommandé pour clé USB** (hybride MBR BIOS + FAT32 UEFI).
   - ou `vektoros-core-x86_64.iso` (2,9 Mo) — idéal pour **VirtualBox / VMware / QEMU / Ventoy**.
2. **Graver sur clé USB (Windows)** :
   - Téléchargez **balenaEtcher** (etcher.balena.io) ou **Rufus** (rufus.ie).
   - Sélectionnez `vektoros-core-x86_64.img` (dans Rufus, choisissez le mode **Image DD** si demandé).
   - Sélectionnez votre clé USB (⚠️ elle sera effacée) puis cliquez **Flash / Démarrer**.
3. **Graver sur clé USB (Linux / macOS)** :
   ```bash
   sudo ./flash-usb-linux-mac.sh vektoros-core-x86_64.img /dev/sdX
   ```
4. **Démarrer le PC sur la clé USB** :
   - Redémarrez le PC et tapotez la touche **Boot Menu** :
     - ASUS : `F8` ou `ESC` | MSI : `F11` | Gigabyte / Dell / Lenovo / Acer : `F12` | HP : `F9` ou `ESC`
   - Sur un PC UEFI récent, désactivez **Secure Boot** dans le BIOS (notre binaire `BOOTX64.EFI` n'est pas signé par Microsoft).
   - Choisissez votre clé USB (entrée `UEFI: ...` ou `USB HDD`).
   - **VektorOS Core démarre !** Tapez `aide`, `bureau`, `info`, `heure`, `jeu`, `couleur`, `reboot`.
5. **Tester sans redémarrer (PC virtuel)** :
   - **VirtualBox** : Nouvelle VM (Type: Other / Unknown 64-bit, 512 Mo RAM) → montez `vektoros-core-x86_64.iso` → Démarrer (marche en BIOS et avec "Activer EFI" !).
   - **QEMU** : `qemu-system-x86_64 -drive format=raw,file=vektoros-core-x86_64.img`

---

## PARTIE B — Obtenir la vraie ISO `VektorOS 26.1 Gaming` (~3,8 Go) et l'installer sur PC

### Méthode 1 : GitHub Actions (GRATUITE, sans Linux, la plus simple !)
1. Créez un compte et un nouveau dépôt sur **https://github.com/new** (ex: `vektoros`).
2. Décompressez ce kit `.zip` et uploadez tous les fichiers dans le dépôt (**attention à bien inclure le dossier caché `.github/workflows/build-iso.yml`**).
3. Ouvrez l'onglet **Actions** → **Build VektorOS Gaming ISO** → **Run workflow**.
4. Attendez ~20 minutes : votre vraie image **`vektoros-26.1-gaming-x86_64.iso`** apparaît dans l'onglet **Releases** de votre dépôt !

### Méthode 2 : Depuis Windows avec Docker Desktop
1. Installez **Docker Desktop** (avec WSL2 activé).
2. Double-cliquez sur **`build-iso-windows.bat`**.
3. L'ISO finale est générée dans le dossier `out\`.

### Méthode 3 : Depuis Arch Linux (ou une VM Arch)
```bash
chmod +x build-vektoros-iso.sh
sudo ./build-vektoros-iso.sh
```

### Installer VektorOS 26.1 Gaming de façon permanente sur votre PC (comme Windows)
1. Gravez `vektoros-26.1-gaming-x86_64.iso` sur une clé USB (8 Go min, 128 Go conseillés pour jouer depuis la clé) avec **Rufus**, **balenaEtcher** ou **Ventoy**.
2. Démarrez le PC sur la clé USB (Secure Boot désactivé).
3. Vous arrivez directement sur le **bureau VektorOS (KDE Plasma, français, AZERTY)** — identifiant `joueur`, mot de passe `vektor`.
4. **Pour l'utiliser depuis la clé USB** : double-cliquez sur **« Installer Minecraft, Epic & Proton-GE »** et connectez-vous à Steam ! (Avec Ventoy + `ventoy.json`, vos données sont sauvegardées dans `vektor_persist_64G.dat`).
5. **Pour l'installer sur le SSD/HDD de votre PC** : double-cliquez sur l'icône du bureau **« Installer VektorOS sur ce PC »** et suivez l'assistant guidé (disque entier ou **dual-boot** à côté de Windows !).

---

## PARTIE C — Compatibilité des jeux & Fortnite / GTA Online

| Jeu | VektorOS 26.1 Gaming (Linux) | Windows 11 To Go (même clé Ventoy) |
| --- | --- | --- |
| **Steam** | ✅ Natif + Proton-GE | ✅ Natif |
| **Minecraft (Java)** | ✅ Natif (Prism Launcher + Sodium) | ✅ Natif |
| **MotoGP 26** | ✅ Steam Proton 9 / DXVK | ✅ Natif |
| **GTA V (Histoire)** | ✅ Proton-GE | ✅ Natif |
| **GTA V (Online)** | ⚠️ Bloqué par BattlEye | ✅ Fonctionne |
| **Fortnite** | ⚠️ Bloqué par Easy Anti-Cheat | ✅ Fonctionne |

> Pour **Fortnite** et **GTA Online**, mettez **Ventoy** sur un SSD externe USB-C (128–256 Go) avec :
> - `/ISO/vektoros-26.1-gaming-x86_64.iso`
> - `/ISO/Windows11_ToGo.vhdx` (créé avec **Hasleo WinToUSB** ou **Rufus** + ISO officiel Windows 11)
> - `/ventoy/ventoy.json` (fourni dans ce kit)
>
> **Alternative prête sans compilation** : si vous ne voulez pas attendre la compilation de l'ISO,
> **Bazzite (KDE)**, **Nobara** ou **CachyOS** sont des distributions Linux gaming gratuites très proches
> de VektorOS, déjà compilées en `.iso` et installables en 10 minutes.
