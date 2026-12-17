#!/usr/bin/env python3
"""
VektorOS Core — Patch & validation PE32+ pour BOOTX64.EFI.
Corrige le drapeau IMAGE_FILE_RELOCS_STRIPPED ajouté par GNU objcopy
et pointe DataDirectory[5] (Base Relocation) vers la section .reloc
afin que tous les firmwares UEFI (EDK2/OVMF, AMI, Insyde, Phoenix, Dell, HP, ASUS)
acceptent de charger l'image à n'importe quelle adresse mémoire.
"""
import struct
import sys

def pe_checksum(data: bytearray, csum_offset: int) -> int:
    total = 0
    length = len(data)
    for i in range(0, length, 2):
        if i == csum_offset or i == csum_offset + 2:
            continue
        word = data[i] | ((data[i + 1] << 8) if i + 1 < length else 0)
        total += word
        total = (total & 0xFFFF) + (total >> 16)
    total = (total & 0xFFFF) + (total >> 16)
    return (total + length) & 0xFFFFFFFF

def patch_efi(path: str) -> None:
    buf = bytearray(open(path, "rb").read())
    assert buf[:2] == b"MZ", "Pas un binaire MZ"
    pe_off = struct.unpack_from("<I", buf, 0x3C)[0]
    assert buf[pe_off:pe_off + 4] == b"PE\x00\x00", "Signature PE invalide"

    coff_off = pe_off + 4
    machine, num_sections, _, _, _, opt_size, chars = struct.unpack_from("<HHIIIHH", buf, coff_off)
    assert machine == 0x8664, f"Machine inattendue: {hex(machine)}"

    # Retirer IMAGE_FILE_RELOCS_STRIPPED (0x0001), ajouter LARGE_ADDRESS_AWARE (0x0020)
    new_chars = (chars & ~0x0001) | 0x0020
    struct.pack_into("<H", buf, coff_off + 18, new_chars)

    opt_off = coff_off + 20
    magic = struct.unpack_from("<H", buf, opt_off)[0]
    assert magic == 0x020B, "Pas un binaire PE32+"

    # Trouver la section .reloc
    sec_off = opt_off + opt_size
    reloc_rva = 0
    reloc_size = 0
    for i in range(num_sections):
        s = sec_off + i * 40
        name = buf[s:s + 8].rstrip(b"\x00").decode("ascii", "ignore")
        vsize, vaddr, rsize, roff = struct.unpack_from("<IIII", buf, s + 8)
        if name == ".reloc":
            reloc_rva = vaddr
            reloc_size = 12  # Taille réelle du bloc IMAGE_REL_BASED_ABSOLUTE
            # Marquer DISCARDABLE | MEM_READ | CNT_INITIALIZED_DATA (0x42000040)
            struct.pack_into("<I", buf, s + 36, 0x42000040)
        elif name == ".rodata":
            # Renommer en .rdata (convention PE standard)
            buf[s:s + 8] = b".rdata\x00\x00"

    assert reloc_rva != 0, "Section .reloc introuvable"

    # DataDirectory[5] dans PE32+ commence à opt_off + 112 + 5*8 = opt_off + 152
    dd5_off = opt_off + 112 + 5 * 8
    struct.pack_into("<II", buf, dd5_off, reloc_rva, reloc_size)

    # Recalculer le checksum PE (opt_off + 64)
    csum_off = opt_off + 64
    struct.pack_into("<I", buf, csum_off, 0)
    csum = pe_checksum(buf, csum_off)
    struct.pack_into("<I", buf, csum_off, csum)

    open(path, "wb").write(buf)
    print(f"[OK] {path} patché : chars={hex(new_chars)}, .reloc RVA={hex(reloc_rva)} size={reloc_size}, checksum={hex(csum)}")

if __name__ == "__main__":
    patch_efi(sys.argv[1])
