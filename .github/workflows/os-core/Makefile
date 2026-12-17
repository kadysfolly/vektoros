# ==============================================================================
# VektorOS Core 1.0 — Makefile (BIOS x86 + UEFI x86_64 + Image USB .img / .iso)
# Prérequis : binutils (as, ld, objcopy), gcc x86_64, python3
# ==============================================================================

BUILD := build

all: $(BUILD)/vektoros-core-x86_64.img $(BUILD)/vektoros-core-x86_64.iso

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/mbr.bin: boot.S | $(BUILD)
	as --32 boot.S -o $(BUILD)/boot.o
	ld -m elf_i386 -Ttext 0x7C00 --oformat binary $(BUILD)/boot.o -o $@

$(BUILD)/kernel16.bin: kernel16.S | $(BUILD)
	as --32 kernel16.S -o $(BUILD)/kernel16.o
	ld -m elf_i386 -Ttext 0x8000 --oformat binary $(BUILD)/kernel16.o -o $@

$(BUILD)/BOOTX64.EFI: efi_main.c efi.ld fix_pe.py | $(BUILD)
	gcc -m64 -ffreestanding -nostdlib -fno-builtin -fno-stack-protector \
	    -mno-red-zone -mabi=ms -fshort-wchar -fpie -mgeneral-regs-only \
	    -fno-asynchronous-unwind-tables -fno-unwind-tables \
	    -O2 -Wall -Wextra -c efi_main.c -o $(BUILD)/efi_main.o
	ld -nostdlib -T efi.ld $(BUILD)/efi_main.o -o $(BUILD)/efi_main.elf
	objcopy --strip-all -j .text -j .rodata -j .data -j .reloc \
	    --target=pei-x86-64 --subsystem=efi-app \
	    $(BUILD)/efi_main.elf $@
	python3 fix_pe.py $@

$(BUILD)/vektoros-core-x86_64.img $(BUILD)/vektoros-core-x86_64.iso: \
		$(BUILD)/mbr.bin $(BUILD)/kernel16.bin $(BUILD)/BOOTX64.EFI build_img.py
	python3 build_img.py

# Tester dans QEMU (si installé sur votre PC) :
run-bios: $(BUILD)/vektoros-core-x86_64.img
	qemu-system-x86_64 -drive format=raw,file=$(BUILD)/vektoros-core-x86_64.img

run-uefi: $(BUILD)/vektoros-core-x86_64.img
	qemu-system-x86_64 -bios /usr/share/ovmf/OVMF.fd -drive format=raw,file=$(BUILD)/vektoros-core-x86_64.img

clean:
	rm -rf $(BUILD)

.PHONY: all clean run-bios run-uefi
