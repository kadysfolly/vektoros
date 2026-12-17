OUTPUT_FORMAT("elf64-x86-64")
ENTRY(efi_main)
SECTIONS {
  . = 0x1000;
  .text : ALIGN(0x1000) {
    *(.text .text.*)
  }
  .rodata : ALIGN(0x1000) {
    *(.rodata .rodata.*)
  }
  .data : ALIGN(0x1000) {
    *(.data .data.*)
    *(.bss .bss.*)
    *(COMMON)
  }
  /* Bloc de relocation vide (IMAGE_REL_BASED_ABSOLUTE) pour compatibilité
   * stricte avec les firmwares UEFI EDK2 / AMI / Insyde / Phoenix. */
  .reloc : ALIGN(0x1000) {
    LONG(0x00000000)   /* Page RVA = 0 */
    LONG(0x0000000C)   /* Block Size = 12 octets */
    SHORT(0x0000)      /* IMAGE_REL_BASED_ABSOLUTE (no-op) */
    SHORT(0x0000)      /* Padding 4 octets */
  }
  /DISCARD/ : {
    *(.eh_frame)
    *(.comment)
    *(.note.*)
  }
}
