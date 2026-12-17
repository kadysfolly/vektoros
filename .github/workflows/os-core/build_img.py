#!/usr/bin/env python3
"""
VektorOS Core 1.0 — Générateur d'images disque bootables (sans outils externes)
Produit :
  1. build/vektoros-core-x86_64.img  (36 Mio — MBR BIOS + Partition FAT32 UEFI ESP)
  2. build/vektoros-core-bios.iso    (~1,5 Mio — ISO 9660 + El Torito BIOS/UEFI)
  3. ../src/data/osBinaries.ts       (binaires compilés encodés en base64 pour le web)
"""
import base64
import hashlib
import math
import os
import struct

HERE = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(HERE, "build")

README_TXT = (
    "VektorOS Core 1.0 - Image disque hybride BIOS + UEFI x86_64\r\n"
    "===========================================================\r\n\r\n"
    "Cette cle USB contient un vrai noyau autonome VektorOS Core :\r\n"
    "  - BIOS Legacy / CSM : MBR (LBA 0) + kernel16.bin (LBA 1..16)\r\n"
    "  - UEFI 64-bit       : /EFI/BOOT/BOOTX64.EFI (PE32+, Secure Boot OFF)\r\n\r\n"
    "Commandes : aide, bureau, info, heure, jeu, couleur, clear, reboot, eteindre\r\n\r\n"
    "Pour l'OS Gaming complet (Steam, Minecraft, GTA V, Fortnite, MotoGP 26),\r\n"
    "utilisez le kit VektorOS 26.1 Gaming ISO (Arch Linux-Zen + KDE Plasma +\r\n"
    "Ventoy Windows 11 To Go).\r\n"
).encode("ascii")

STARTUP_NSH = b"\\EFI\\BOOT\\BOOTX64.EFI\r\n"


def make_dir_entry(name11: bytes, attr: int, cluster: int, size: int) -> bytes:
    assert len(name11) == 11
    ent = bytearray(32)
    ent[0:11] = name11
    ent[11] = attr
    # Date/heure fixe propre : 2026-04-01 12:00:00
    dos_time = (12 << 11)
    dos_date = ((2026 - 1980) << 9) | (4 << 5) | 1
    struct.pack_into("<HHH", ent, 14, dos_time, dos_date, dos_date)
    struct.pack_into("<H", ent, 20, (cluster >> 16) & 0xFFFF)
    struct.pack_into("<HH", ent, 22, dos_time, dos_date)
    struct.pack_into("<H", ent, 26, cluster & 0xFFFF)
    struct.pack_into("<I", ent, 28, size)
    return bytes(ent)


def build_fat32_partition(total_sectors: int, hidden_sectors: int, efi_bytes: bytes) -> bytes:
    """Construit une partition FAT32 100% conforme (Microsoft FAT32 / UEFI)."""
    bps = 512
    spc = 1
    rsvd = 32
    num_fats = 2
    # Calcul exact de FATSz32
    fat_sz = 1
    while True:
        data_secs = total_sectors - rsvd - num_fats * fat_sz
        clusters = data_secs // spc
        needed = math.ceil((clusters + 2) * 4 / bps)
        if needed == fat_sz:
            break
        fat_sz = needed
    assert clusters >= 65525, f"Pas assez de clusters pour FAT32: {clusters}"

    part = bytearray(total_sectors * bps)

    # --- VBR (BPB FAT32) ---
    vbr = bytearray(512)
    vbr[0:3] = b"\xEB\x58\x90"
    vbr[3:11] = b"VEKTOROS"
    struct.pack_into("<H", vbr, 11, bps)
    vbr[13] = spc
    struct.pack_into("<H", vbr, 14, rsvd)
    vbr[16] = num_fats
    struct.pack_into("<H", vbr, 17, 0)              # RootEntCnt = 0 (FAT32)
    struct.pack_into("<H", vbr, 19, 0)              # TotSec16 = 0
    vbr[21] = 0xF8                                  # Media = fixed/USB HDD
    struct.pack_into("<H", vbr, 22, 0)              # FATSz16 = 0
    struct.pack_into("<H", vbr, 24, 63)             # SecPerTrk
    struct.pack_into("<H", vbr, 26, 255)            # NumHeads
    struct.pack_into("<I", vbr, 28, hidden_sectors) # HiddSec
    struct.pack_into("<I", vbr, 32, total_sectors)  # TotSec32
    struct.pack_into("<I", vbr, 36, fat_sz)         # FATSz32
    struct.pack_into("<H", vbr, 40, 0)              # ExtFlags
    struct.pack_into("<H", vbr, 42, 0)              # FSVer
    struct.pack_into("<I", vbr, 44, 2)              # RootClus = 2
    struct.pack_into("<H", vbr, 48, 1)              # FSInfo = 1
    struct.pack_into("<H", vbr, 50, 6)              # BkBootSec = 6
    vbr[64] = 0x80                                  # DrvNum
    vbr[66] = 0x29                                  # BootSig
    struct.pack_into("<I", vbr, 67, 0x2601564B)     # VolID
    vbr[71:82] = b"VEKTOROS   "
    vbr[82:90] = b"FAT32   "
    # Petit stub boot (au cas où quelqu'un tente de booter le VBR directement)
    vbr[90:92] = b"\xF4\xEB"
    vbr[92] = 0xFD
    vbr[510] = 0x55
    vbr[511] = 0xAA

    # --- FSInfo (secteur 1) ---
    fsi = bytearray(512)
    struct.pack_into("<I", fsi, 0, 0x41615252)
    struct.pack_into("<I", fsi, 484, 0x61417272)
    struct.pack_into("<I", fsi, 488, 0xFFFFFFFF)    # Free_Count (inconnu)
    struct.pack_into("<I", fsi, 492, 2)             # Nxt_Free (mis à jour plus bas)
    fsi[510] = 0x55
    fsi[511] = 0xAA

    # --- Table FAT ---
    fat = bytearray(fat_sz * bps)
    def set_fat(cl: int, val: int) -> None:
        struct.pack_into("<I", fat, cl * 4, val & 0x0FFFFFFF)

    set_fat(0, 0x0FFFFFF8)
    set_fat(1, 0x0FFFFFFF)

    data_start = (rsvd + num_fats * fat_sz) * bps
    clus_bytes = spc * bps
    next_free = 2

    def alloc_chain(blob: bytes) -> int:
        nonlocal next_free
        n = max(1, math.ceil(len(blob) / clus_bytes))
        first = next_free
        for i in range(n):
            cl = first + i
            set_fat(cl, 0x0FFFFFFF if i == n - 1 else cl + 1)
            chunk = blob[i * clus_bytes:(i + 1) * clus_bytes]
            off = data_start + (cl - 2) * clus_bytes
            part[off:off + len(chunk)] = chunk
        next_free += n
        return first

    # Réserver clusters 2 (root), 3 (/EFI), 4 (/EFI/BOOT)
    root_cl = alloc_chain(b"\x00" * clus_bytes)   # 2
    efi_cl = alloc_chain(b"\x00" * clus_bytes)    # 3
    boot_cl = alloc_chain(b"\x00" * clus_bytes)   # 4
    readme_cl = alloc_chain(README_TXT)
    nsh_cl = alloc_chain(STARTUP_NSH)
    efi_file_cl = alloc_chain(efi_bytes)

    # Écrire le répertoire racine (cluster 2)
    root_dir = bytearray(clus_bytes)
    root_entries = [
        make_dir_entry(b"VEKTOROS   ", 0x08, 0, 0),
        make_dir_entry(b"EFI        ", 0x10, efi_cl, 0),
        make_dir_entry(b"README  TXT", 0x20, readme_cl, len(README_TXT)),
        make_dir_entry(b"STARTUP NSH", 0x20, nsh_cl, len(STARTUP_NSH)),
    ]
    for i, e in enumerate(root_entries):
        root_dir[i * 32:(i + 1) * 32] = e
    off = data_start + (root_cl - 2) * clus_bytes
    part[off:off + clus_bytes] = root_dir

    # /EFI (cluster 3)
    efi_dir = bytearray(clus_bytes)
    for i, e in enumerate([
        make_dir_entry(b".          ", 0x10, efi_cl, 0),
        make_dir_entry(b"..         ", 0x10, 0, 0),
        make_dir_entry(b"BOOT       ", 0x10, boot_cl, 0),
    ]):
        efi_dir[i * 32:(i + 1) * 32] = e
    off = data_start + (efi_cl - 2) * clus_bytes
    part[off:off + clus_bytes] = efi_dir

    # /EFI/BOOT (cluster 4)
    boot_dir = bytearray(clus_bytes)
    for i, e in enumerate([
        make_dir_entry(b".          ", 0x10, boot_cl, 0),
        make_dir_entry(b"..         ", 0x10, efi_cl, 0),
        make_dir_entry(b"BOOTX64 EFI", 0x20, efi_file_cl, len(efi_bytes)),
    ]):
        boot_dir[i * 32:(i + 1) * 32] = e
    off = data_start + (boot_cl - 2) * clus_bytes
    part[off:off + clus_bytes] = boot_dir

    # Mettre à jour FSInfo
    free_count = clusters - (next_free - 2)
    struct.pack_into("<I", fsi, 488, free_count)
    struct.pack_into("<I", fsi, 492, next_free)

    # Écrire VBR, FSInfo, copies de sauvegarde et les 2 FAT
    part[0:512] = vbr
    part[512:1024] = fsi
    part[6 * 512:7 * 512] = vbr
    part[7 * 512:8 * 512] = fsi
    fat1_off = rsvd * bps
    part[fat1_off:fat1_off + len(fat)] = fat
    part[fat1_off + len(fat):fat1_off + 2 * len(fat)] = fat
    return bytes(part)


def build_fat12_floppy_efi(efi_bytes: bytes) -> bytes:
    """Construit une image disquette FAT12 1,44 Mio contenant /EFI/BOOT/BOOTX64.EFI."""
    total_sectors = 2880
    bps = 512
    spc = 1
    rsvd = 1
    num_fats = 2
    root_entries = 224
    fat_sz = 9
    img = bytearray(total_sectors * bps)

    vbr = bytearray(512)
    vbr[0:3] = b"\xEB\x3C\x90"
    vbr[3:11] = b"VEKTOROS"
    struct.pack_into("<H", vbr, 11, bps)
    vbr[13] = spc
    struct.pack_into("<H", vbr, 14, rsvd)
    vbr[16] = num_fats
    struct.pack_into("<H", vbr, 17, root_entries)
    struct.pack_into("<H", vbr, 19, total_sectors)
    vbr[21] = 0xF0
    struct.pack_into("<H", vbr, 22, fat_sz)
    struct.pack_into("<H", vbr, 24, 18)
    struct.pack_into("<H", vbr, 26, 2)
    vbr[38] = 0x29
    struct.pack_into("<I", vbr, 39, 0x2601564C)
    vbr[43:54] = b"VEKTOREFI  "
    vbr[54:62] = b"FAT12   "
    vbr[510] = 0x55
    vbr[511] = 0xAA
    img[0:512] = vbr

    fat = bytearray(fat_sz * bps)
    def set_fat12(cl: int, val: int) -> None:
        off = cl + (cl // 2)
        if cl & 1:
            fat[off] = (fat[off] & 0x0F) | ((val << 4) & 0xF0)
            fat[off + 1] = (val >> 4) & 0xFF
        else:
            fat[off] = val & 0xFF
            fat[off + 1] = (fat[off + 1] & 0xF0) | ((val >> 8) & 0x0F)

    set_fat12(0, 0xFF0)
    set_fat12(1, 0xFFF)

    root_off = (rsvd + num_fats * fat_sz) * bps
    root_secs = (root_entries * 32) // bps
    data_off = root_off + root_secs * bps
    next_cl = 2

    def alloc(blob: bytes) -> int:
        nonlocal next_cl
        n = max(1, math.ceil(len(blob) / bps))
        first = next_cl
        for i in range(n):
            cl = first + i
            set_fat12(cl, 0xFFF if i == n - 1 else cl + 1)
            chunk = blob[i * bps:(i + 1) * bps]
            o = data_off + (cl - 2) * bps
            img[o:o + len(chunk)] = chunk
        next_cl += n
        return first

    efi_cl = alloc(b"\x00" * bps)
    boot_cl = alloc(b"\x00" * bps)
    file_cl = alloc(efi_bytes)

    # Root dir
    img[root_off:root_off + 32] = make_dir_entry(b"EFI        ", 0x10, efi_cl, 0)
    # /EFI
    eo = data_off + (efi_cl - 2) * bps
    img[eo:eo + 32] = make_dir_entry(b".          ", 0x10, efi_cl, 0)
    img[eo + 32:eo + 64] = make_dir_entry(b"..         ", 0x10, 0, 0)
    img[eo + 64:eo + 96] = make_dir_entry(b"BOOT       ", 0x10, boot_cl, 0)
    # /EFI/BOOT
    bo = data_off + (boot_cl - 2) * bps
    img[bo:bo + 32] = make_dir_entry(b".          ", 0x10, boot_cl, 0)
    img[bo + 32:bo + 64] = make_dir_entry(b"..         ", 0x10, efi_cl, 0)
    img[bo + 64:bo + 96] = make_dir_entry(b"BOOTX64 EFI", 0x20, file_cl, len(efi_bytes))

    img[bps:bps + len(fat)] = fat
    img[bps + len(fat):bps + 2 * len(fat)] = fat
    return bytes(img)


def lba_to_chs(lba: int) -> bytes:
    spt = 63
    heads = 255
    c = lba // (heads * spt)
    if c > 1023:
        return bytes([0xFE, 0xFF, 0xFF])
    rem = lba % (heads * spt)
    h = rem // spt
    s = (rem % spt) + 1
    return bytes([h & 0xFF, (s & 0x3F) | ((c >> 2) & 0xC0), c & 0xFF])


def build_hybrid_img(mbr: bytes, k16: bytes, efi: bytes) -> bytes:
    assert len(mbr) == 512 and mbr[510:512] == b"\x55\xAA"
    assert len(k16) <= 16 * 512, "kernel16.bin dépasse 16 secteurs (8 Ko)"

    esp_start = 2048        # 1 Mio aligné
    esp_sectors = 71680     # 35 Mio -> total 36 Mio (FAT32 valide >= 65525 clusters)
    total_sectors = esp_start + esp_sectors

    img = bytearray(total_sectors * 512)
    img[0:512] = mbr

    # Partition 1 : EFI System Partition (0xEF), active (0x80)
    p1 = bytearray(16)
    p1[0] = 0x80
    p1[1:4] = lba_to_chs(esp_start)
    p1[4] = 0xEF
    p1[5:8] = lba_to_chs(esp_start + esp_sectors - 1)
    struct.pack_into("<II", p1, 8, esp_start, esp_sectors)
    img[446:462] = p1

    # Stage 2 BIOS kernel dans la zone MBR gap (LBA 1..16)
    img[512:512 + len(k16)] = k16

    # Partition FAT32 ESP
    esp = build_fat32_partition(esp_sectors, esp_start, efi)
    img[esp_start * 512:(esp_start + esp_sectors) * 512] = esp
    return bytes(img)


def both_u16(v: int) -> bytes:
    return struct.pack("<H", v) + struct.pack(">H", v)


def both_u32(v: int) -> bytes:
    return struct.pack("<I", v) + struct.pack(">I", v)


def iso_dir_record(name: bytes, lba: int, size: int, flags: int) -> bytes:
    length = 33 + len(name)
    if length % 2 == 1:
        length += 1
    rec = bytearray(length)
    rec[0] = length
    rec[2:10] = both_u32(lba)
    rec[10:18] = both_u32(size)
    # Date 2026-04-01 12:00:00 GMT
    rec[18:25] = bytes([126, 4, 1, 12, 0, 0, 0])
    rec[25] = flags
    rec[28:32] = both_u16(1)
    rec[32] = len(name)
    rec[33:33 + len(name)] = name
    return bytes(rec)


def build_eltorito_iso(mbr: bytes, k16: bytes, efi: bytes) -> bytes:
    """ISO 9660 + El Torito bootable (BIOS floppy 1.44M + UEFI EFI System Image)."""
    SEC = 2048
    # Image disquette BIOS 1,44 Mio (2880 * 512 = 1 474 560 = 720 secteurs ISO de 2048)
    bios_fd = bytearray(2880 * 512)
    bios_fd[0:512] = mbr
    bios_fd[512:512 + len(k16)] = k16
    bios_iso_secs = len(bios_fd) // SEC  # 720

    # Image disquette FAT12 UEFI 1,44 Mio
    efi_fd = build_fat12_floppy_efi(efi)
    efi_iso_secs = len(efi_fd) // SEC    # 720

    # Plan des secteurs ISO (2048 octets) :
    # 0..15  : System Area (0)
    # 16     : Primary Volume Descriptor (PVD)
    # 17     : El Torito Boot Record Volume Descriptor
    # 18     : Volume Descriptor Set Terminator
    # 19     : El Torito Boot Catalog
    # 20     : Root Directory
    # 21     : Path Table L
    # 22     : Path Table M
    # 23     : README.TXT
    # 24..743: BIOS floppy boot image (720 secs)
    # 744..1463: UEFI EFI FAT12 image (720 secs)
    lba_cat = 19
    lba_root = 20
    lba_ptl = 21
    lba_ptm = 22
    lba_readme = 23
    lba_bios = 24
    lba_efi = lba_bios + bios_iso_secs
    total_secs = lba_efi + efi_iso_secs

    iso = bytearray(total_secs * SEC)

    # --- PVD (LBA 16) ---
    pvd = bytearray(SEC)
    pvd[0] = 1
    pvd[1:6] = b"CD001"
    pvd[6] = 1
    pvd[8:40] = b"VEKTOROS".ljust(32, b" ")
    pvd[40:72] = b"VEKTOROS_CORE_1_0".ljust(32, b" ")
    pvd[80:88] = both_u32(total_secs)
    pvd[120:124] = both_u16(1)
    pvd[124:128] = both_u16(1)
    pvd[128:132] = both_u16(SEC)
    pvd[132:140] = both_u32(10)              # Path table size
    struct.pack_into("<I", pvd, 140, lba_ptl)
    struct.pack_into(">I", pvd, 148, lba_ptm)
    root_dot = iso_dir_record(b"\x00", lba_root, SEC, 0x02)
    pvd[156:156 + len(root_dot)] = root_dot
    pvd[190:318] = b" " * 128
    pvd[318:446] = b"VEKTOROS".ljust(128, b" ")
    pvd[446:574] = b"VEKTOROS BUILDER".ljust(128, b" ")
    pvd[574:702] = b"VEKTOROS CORE 1.0".ljust(128, b" ")
    ts = b"2026040112000000\x00"
    pvd[813:830] = ts
    pvd[830:847] = ts
    pvd[847:864] = b"0000000000000000\x00"
    pvd[864:881] = ts
    pvd[881] = 1
    iso[16 * SEC:17 * SEC] = pvd

    # --- El Torito Boot Record (LBA 17) ---
    br = bytearray(SEC)
    br[0] = 0
    br[1:6] = b"CD001"
    br[6] = 1
    br[7:39] = b"EL TORITO SPECIFICATION".ljust(32, b"\x00")
    struct.pack_into("<I", br, 71, lba_cat)
    iso[17 * SEC:18 * SEC] = br

    # --- Terminator (LBA 18) ---
    term = bytearray(SEC)
    term[0] = 255
    term[1:6] = b"CD001"
    term[6] = 1
    iso[18 * SEC:19 * SEC] = term

    # --- Boot Catalog (LBA 19) ---
    cat = bytearray(SEC)
    # Validation Entry (32 bytes)
    val = bytearray(32)
    val[0] = 0x01           # Header ID
    val[1] = 0x00           # Platform x86 BIOS
    val[4:28] = b"VektorOS Core 1.0".ljust(24, b"\x00")
    val[30] = 0x55
    val[31] = 0xAA
    # Checksum (somme 16-bit == 0)
    s = 0
    for i in range(0, 32, 2):
        s = (s + struct.unpack_from("<H", val, i)[0]) & 0xFFFF
    struct.pack_into("<H", val, 28, (-s) & 0xFFFF)
    cat[0:32] = val

    # Initial/Default Entry — BIOS 1.44 MB floppy emulation
    dflt = bytearray(32)
    dflt[0] = 0x88          # Bootable
    dflt[1] = 0x02          # 1.44 MB diskette emulation
    struct.pack_into("<H", dflt, 2, 0x0000)   # Load segment (default 0x07C0)
    dflt[4] = 0x00          # System type
    struct.pack_into("<H", dflt, 6, 1)        # Virtual sectors loaded (1 for floppy emu)
    struct.pack_into("<I", dflt, 8, lba_bios)
    cat[32:64] = dflt

    # Section Header Entry — UEFI (Platform ID 0xEF, last section 0x91)
    sh = bytearray(32)
    sh[0] = 0x91            # Final header indicator
    sh[1] = 0xEF            # UEFI platform
    struct.pack_into("<H", sh, 2, 1)          # 1 entry follows
    sh[4:32] = b"VektorOS UEFI x86_64".ljust(28, b"\x00")
    cat[64:96] = sh

    # Section Entry — UEFI no-emulation (2880 virtual 512-byte sectors)
    ue = bytearray(32)
    ue[0] = 0x88            # Bootable
    ue[1] = 0x00            # No emulation
    struct.pack_into("<H", ue, 6, 2880)
    struct.pack_into("<I", ue, 8, lba_efi)
    cat[96:128] = ue
    iso[lba_cat * SEC:(lba_cat + 1) * SEC] = cat

    # --- Root Directory (LBA 20) ---
    rd = bytearray(SEC)
    recs = [
        iso_dir_record(b"\x00", lba_root, SEC, 0x02),
        iso_dir_record(b"\x01", lba_root, SEC, 0x02),
        iso_dir_record(b"README.TXT;1", lba_readme, len(README_TXT), 0x00),
        iso_dir_record(b"BOOT.IMG;1", lba_bios, len(bios_fd), 0x00),
        iso_dir_record(b"EFIBOOT.IMG;1", lba_efi, len(efi_fd), 0x00),
    ]
    pos = 0
    for r in recs:
        rd[pos:pos + len(r)] = r
        pos += len(r)
    iso[lba_root * SEC:(lba_root + 1) * SEC] = rd

    # --- Path Tables (LBA 21, 22) ---
    ptl = struct.pack("<BBIHBB", 1, 0, lba_root, 1, 0, 0)
    ptm = struct.pack(">BBIHBB", 1, 0, lba_root, 1, 0, 0)
    iso[lba_ptl * SEC:lba_ptl * SEC + len(ptl)] = ptl
    iso[lba_ptm * SEC:lba_ptm * SEC + len(ptm)] = ptm

    # --- README.TXT + Boot Images ---
    iso[lba_readme * SEC:lba_readme * SEC + len(README_TXT)] = README_TXT
    iso[lba_bios * SEC:lba_bios * SEC + len(bios_fd)] = bios_fd
    iso[lba_efi * SEC:lba_efi * SEC + len(efi_fd)] = efi_fd
    return bytes(iso)


def write_ts_module(mbr: bytes, k16: bytes, efi: bytes, img_sha: str, iso_sha: str) -> None:
    out_path = os.path.normpath(os.path.join(HERE, "..", "src", "data", "osBinaries.ts"))
    ts = f"""// Fichier généré automatiquement par os-core/build_img.py
// Contient les vrais binaires compilés de VektorOS Core 1.0 (x86 BIOS + x86_64 UEFI).
// Pour recompiler depuis les sources : cd os-core && make

export const OS_BINARIES = {{
  version: "1.0.0",
  arch: "x86 / x86_64 (BIOS + UEFI)",
  mbrSize: {len(mbr)},
  kernel16Size: {len(k16)},
  efiSize: {len(efi)},
  mbrSha256: "{hashlib.sha256(mbr).hexdigest()}",
  kernel16Sha256: "{hashlib.sha256(k16).hexdigest()}",
  efiSha256: "{hashlib.sha256(efi).hexdigest()}",
  expectedImgSha256: "{img_sha}",
  expectedIsoSha256: "{iso_sha}",
  mbrBase64: "{base64.b64encode(mbr).decode('ascii')}",
  kernel16Base64: "{base64.b64encode(k16).decode('ascii')}",
  efiBase64: "{base64.b64encode(efi).decode('ascii')}",
}} as const;
"""
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(ts)
    print(f"[OK] Module TypeScript généré : {out_path} ({os.path.getsize(out_path)} octets)")


def main() -> None:
    mbr = open(os.path.join(BUILD, "mbr.bin"), "rb").read()
    k16 = open(os.path.join(BUILD, "kernel16.bin"), "rb").read()
    efi = open(os.path.join(BUILD, "BOOTX64.EFI"), "rb").read()

    img = build_hybrid_img(mbr, k16, efi)
    img_path = os.path.join(BUILD, "vektoros-core-x86_64.img")
    open(img_path, "wb").write(img)
    img_sha = hashlib.sha256(img).hexdigest()
    print(f"[OK] {img_path} ({len(img)} octets, SHA-256={img_sha[:16]}...)")

    iso = build_eltorito_iso(mbr, k16, efi)
    iso_path = os.path.join(BUILD, "vektoros-core-x86_64.iso")
    open(iso_path, "wb").write(iso)
    iso_sha = hashlib.sha256(iso).hexdigest()
    print(f"[OK] {iso_path} ({len(iso)} octets, SHA-256={iso_sha[:16]}...)")

    write_ts_module(mbr, k16, efi, img_sha, iso_sha)


if __name__ == "__main__":
    main()
