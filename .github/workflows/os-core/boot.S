/* ============================================================================
 * VektorOS Core 1.0 — MBR Bootloader (x86 16-bit Real Mode, BIOS)
 * Taille exacte : 512 octets (secteur LBA 0)
 * Charge le noyau Stage 2 (LBA 1..16 = 8 Ko) à l'adresse 0x0000:0x8000
 * Compatible : BIOS Legacy, CSM, QEMU, VirtualBox, VMware, clé USB (HDD/FDD)
 * La table des partitions MBR (octets 446..509) est préservée pour l'ESP UEFI.
 * ============================================================================ */

.code16
.intel_syntax noprefix
.section .text
.global _start

.equ STAGE2_LOAD_ADDR, 0x8000
.equ STAGE2_SECTORS,   16
.equ STAGE2_START_LBA, 1

_start:
    cli
    /* Normaliser CS:IP à 0x0000:0x7C00 (certains BIOS sautent à 0x07C0:0x0000) */
    ljmp 0x0000, offset start_cs

start_cs:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti
    cld

    /* Sauvegarder le lecteur de démarrage fourni par le BIOS dans DL */
    mov byte ptr [boot_drive], dl

    /* Afficher message court de boot */
    mov si, offset msg_boot
    call print_str

    /* Tenter d'abord la lecture LBA étendue (INT 13h, AH=41h puis AH=42h) */
    mov ah, 0x41
    mov bx, 0x55AA
    mov dl, byte ptr [boot_drive]
    int 0x13
    jc try_chs
    cmp bx, 0xAA55
    jne try_chs
    test cx, 0x0001
    jz try_chs

    /* Lecture LBA via Disk Address Packet (DAP) */
    mov si, offset dap
    mov ah, 0x42
    mov dl, byte ptr [boot_drive]
    int 0x13
    jnc load_ok

try_chs:
    /* Repli CHS classique (disquette / vieux BIOS) : 3 tentatives */
    mov byte ptr [retries], 3
chs_loop:
    xor ah, ah
    mov dl, byte ptr [boot_drive]
    int 0x13

    mov ax, (0x02 << 8) | STAGE2_SECTORS
    mov cx, 0x0002          /* Cylindre 0, Secteur 2 (LBA 1) */
    xor dh, dh              /* Tête 0 */
    mov dl, byte ptr [boot_drive]
    mov bx, STAGE2_LOAD_ADDR
    int 0x13
    jnc load_ok

    dec byte ptr [retries]
    jnz chs_loop

disk_error:
    mov si, offset msg_err
    call print_str
halt_loop:
    hlt
    jmp halt_loop

load_ok:
    /* Vérifier la signature magique 'VK' du noyau Stage 2 */
    cmp word ptr [STAGE2_LOAD_ADDR], 0x4B56
    jne disk_error

    /* Passer le numéro de lecteur dans DL et sauter au noyau (après signature) */
    mov dl, byte ptr [boot_drive]
    ljmp 0x0000, (STAGE2_LOAD_ADDR + 2)

/* print_str : affiche la chaîne ASCIIZ pointée par DS:SI */
print_str:
    lodsb
    test al, al
    jz .done
    mov ah, 0x0E
    mov bx, 0x0007
    int 0x10
    jmp print_str
.done:
    ret

/* Disk Address Packet (16 octets) pour INT 13h AH=42h */
.align 4
dap:
    .byte 0x10              /* Taille du DAP = 16 */
    .byte 0x00              /* Réservé */
    .word STAGE2_SECTORS    /* Nombre de secteurs à lire */
    .word STAGE2_LOAD_ADDR  /* Offset destination */
    .word 0x0000            /* Segment destination */
    .quad STAGE2_START_LBA  /* LBA de départ (64-bit) */

boot_drive: .byte 0x80
retries:    .byte 3

msg_boot: .asciz "VektorOS MBR: chargement...\r\n"
msg_err:  .asciz "Erreur lecture disque VektorOS.\r\n"

/* Remplissage jusqu'à l'octet 440 (signature disque + table MBR 446..509) */
.org 440
    .long 0x564B5452        /* Signature disque 'VKTR' */
    .word 0x0000
    /* 4 entrées de partition (64 octets) — remplies par build_img.py / JS */
    .space 64, 0
    .word 0xAA55            /* Signature boot MBR obligatoire */
