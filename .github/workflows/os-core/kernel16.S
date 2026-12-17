/* ============================================================================
 * VektorOS Core 1.0 — Noyau BIOS x86 (16-bit Real Mode)
 * Chargé à 0x0000:0x8000 (jusqu'à 16 secteurs = 8192 octets)
 * Fonctionnalités réelles sur matériel :
 *   - Interface couleur VGA 80x25 (barre de titre + barre d'état)
 *   - Shell interactif en français (aide, info, heure, bureau, jeu, couleur,
 *     clear, apropos, reboot, eteindre)
 *   - Détection CPU (CPUID vendor), RAM (INT 12h + INT 15h E801h/88h), RTC
 *   - Mini-bureau texte interactif (menu 1..5)
 *   - Mini-jeu d'esquive temps réel (Vektor Dodge) via INT 16h + INT 1Ah
 *   - Redémarrage et arrêt réel (APM INT 15h)
 * ============================================================================ */

.code16
.intel_syntax noprefix
.section .text
.global _start

_start:
    .word 0x4B56            /* Signature magique 'VK' vérifiée par le MBR */

kernel_entry:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7B00
    sti
    cld

    mov byte ptr [boot_drive], dl

    /* Mode texte VGA 80x25 16 couleurs */
    mov ax, 0x0003
    int 0x10

    /* Désactiver le clignotement pour avoir 16 couleurs de fond */
    mov ax, 0x1003
    xor bx, bx
    int 0x10

    /* Lire la RAM de base (Ko) */
    int 0x12
    mov word ptr [base_mem_kb], ax

    /* Lire la RAM étendue (Mo approx) via INT 15h AX=E801h */
    xor cx, cx
    xor dx, dx
    mov ax, 0xE801
    int 0x15
    jc .ram_fallback
    test cx, cx
    jnz .use_cxdx
    mov cx, ax
    mov dx, bx
.use_cxdx:
    /* CX = Ko entre 1M..16M, DX = blocs de 64 Ko au-dessus de 16M */
    shr cx, 10              /* -> Mo */
    shr dx, 4               /* -> Mo */
    add cx, dx
    inc cx                  /* +1 Mo base */
    mov word ptr [ext_mem_mb], cx
    jmp .ram_done
.ram_fallback:
    mov ah, 0x88
    int 0x15
    jc .ram_done
    shr ax, 10
    inc ax
    mov word ptr [ext_mem_mb], ax
.ram_done:

    /* Détecter le vendeur CPU via CPUID (si supporté) */
    call detect_cpu

    /* Afficher l'écran d'accueil */
    call draw_shell_screen

shell_loop:
    /* Afficher l'invite */
    mov bl, byte ptr [accent_attr]
    mov si, offset str_prompt
    call print_color

    /* Lire une ligne */
    mov di, offset cmd_buf
    mov cx, 62
    call read_line

    /* Ignorer ligne vide */
    cmp byte ptr [cmd_buf], 0
    je shell_loop

    /* Dispatcher les commandes */
    mov si, offset cmd_buf
    mov di, offset c_aide
    call streq
    jc do_help

    mov si, offset cmd_buf
    mov di, offset c_help
    call streq
    jc do_help

    mov si, offset cmd_buf
    mov di, offset c_info
    call streq
    jc do_info

    mov si, offset cmd_buf
    mov di, offset c_heure
    call streq
    jc do_time

    mov si, offset cmd_buf
    mov di, offset c_bureau
    call streq
    jc do_desktop

    mov si, offset cmd_buf
    mov di, offset c_jeu
    call streq
    jc do_game

    mov si, offset cmd_buf
    mov di, offset c_couleur
    call streq
    jc do_color

    mov si, offset cmd_buf
    mov di, offset c_clear
    call streq
    jc do_clear

    mov si, offset cmd_buf
    mov di, offset c_cls
    call streq
    jc do_clear

    mov si, offset cmd_buf
    mov di, offset c_apropos
    call streq
    jc do_about

    mov si, offset cmd_buf
    mov di, offset c_reboot
    call streq
    jc do_reboot

    mov si, offset cmd_buf
    mov di, offset c_eteindre
    call streq
    jc do_shutdown

    mov bl, 0x0C
    mov si, offset str_unknown
    call print_color
    jmp shell_loop

/* ==================== COMMANDES ==================== */

do_help:
    mov bl, 0x0F
    mov si, offset str_help
    call print_color
    jmp shell_loop

do_clear:
    call draw_shell_screen
    jmp shell_loop

do_color:
    mov al, byte ptr [theme_idx]
    inc al
    and al, 3
    mov byte ptr [theme_idx], al
    cmp al, 0
    je .th0
    cmp al, 1
    je .th1
    cmp al, 2
    je .th2
    mov byte ptr [bar_attr], 0x4F     /* Rouge */
    mov byte ptr [accent_attr], 0x0C
    jmp .th_apply
.th0:
    mov byte ptr [bar_attr], 0x1F     /* Bleu cobalt */
    mov byte ptr [accent_attr], 0x0B
    jmp .th_apply
.th1:
    mov byte ptr [bar_attr], 0x2F     /* Vert émeraude */
    mov byte ptr [accent_attr], 0x0A
    jmp .th_apply
.th2:
    mov byte ptr [bar_attr], 0x5F     /* Violet */
    mov byte ptr [accent_attr], 0x0D
.th_apply:
    call draw_shell_screen
    mov bl, 0x0A
    mov si, offset str_theme_ok
    call print_color
    jmp shell_loop

do_info:
    mov bl, 0x0B
    mov si, offset str_info_hdr
    call print_color

    mov bl, 0x07
    mov si, offset str_info_cpu
    call print_color
    mov bl, 0x0F
    mov si, offset cpu_vendor
    call print_color
    call print_nl

    mov bl, 0x07
    mov si, offset str_info_ram
    call print_color
    mov ax, word ptr [ext_mem_mb]
    call print_u16
    mov bl, 0x07
    mov si, offset str_info_ram2
    call print_color
    mov ax, word ptr [base_mem_kb]
    call print_u16
    mov bl, 0x07
    mov si, offset str_info_kb
    call print_color

    mov bl, 0x07
    mov si, offset str_info_drv
    call print_color
    xor ah, ah
    mov al, byte ptr [boot_drive]
    call print_hex8
    call print_nl

    mov bl, 0x07
    mov si, offset str_info_mode
    call print_color
    jmp shell_loop

do_time:
    mov bl, 0x07
    mov si, offset str_time_lbl
    call print_color

    mov ah, 0x02
    int 0x1A
    jc .t_err
    mov al, ch
    call print_hex8
    mov al, ':'
    call putc
    mov al, cl
    call print_hex8
    mov al, ':'
    call putc
    mov al, dh
    call print_hex8
    mov al, ' '
    call putc
    mov al, '-'
    call putc
    mov al, ' '
    call putc

    mov ah, 0x04
    int 0x1A
    jc .t_nl
    mov al, dl
    call print_hex8
    mov al, '/'
    call putc
    mov al, dh
    call print_hex8
    mov al, '/'
    call putc
    mov al, ch
    call print_hex8
    mov al, cl
    call print_hex8
.t_nl:
    call print_nl
    jmp shell_loop
.t_err:
    mov bl, 0x0C
    mov si, offset str_time_err
    call print_color
    jmp shell_loop

do_about:
    mov bl, 0x0E
    mov si, offset str_about
    call print_color
    jmp shell_loop

do_reboot:
    mov bl, 0x0E
    mov si, offset str_reboot
    call print_color
    /* Courte pause */
    mov cx, 0x0008
    xor dx, dx
    mov ah, 0x86
    int 0x15
    /* Warm reboot BIOS */
    mov word ptr [0x0472], 0x1234
    ljmp 0xFFFF, 0x0000

do_shutdown:
    mov bl, 0x0E
    mov si, offset str_shutdown
    call print_color
    /* Connexion APM 1.1+ puis Power Off */
    mov ax, 0x5301
    xor bx, bx
    int 0x15
    mov ax, 0x530E
    xor bx, bx
    mov cx, 0x0102
    int 0x15
    mov ax, 0x5307
    mov bx, 0x0001
    mov cx, 0x0003
    int 0x15
    /* Fallback halt */
    cli
.sh_halt:
    hlt
    jmp .sh_halt

/* ==================== MINI-BUREAU TEXTE ==================== */

do_desktop:
    call clear_bg_blue
    call draw_top_bar

    /* Fenêtre centrée */
    mov dh, 5
    mov dl, 14
    mov ch, 14
    mov cl, 52
    mov bh, 0x70            /* Gris clair sur noir (style Windows classique) */
    call draw_box

    mov dh, 6
    mov dl, 16
    call set_cursor
    mov bl, 0x1F
    mov si, offset str_desk_title
    call print_color

    mov dh, 8
    mov dl, 18
    call set_cursor
    mov bl, 0x70
    mov si, offset str_desk_1
    call print_color

    mov dh, 10
    mov dl, 18
    call set_cursor
    mov bl, 0x70
    mov si, offset str_desk_2
    call print_color

    mov dh, 12
    mov dl, 18
    call set_cursor
    mov bl, 0x70
    mov si, offset str_desk_3
    call print_color

    mov dh, 14
    mov dl, 18
    call set_cursor
    mov bl, 0x70
    mov si, offset str_desk_4
    call print_color

    mov dh, 16
    mov dl, 18
    call set_cursor
    mov bl, 0x70
    mov si, offset str_desk_5
    call print_color

    call draw_bottom_bar

.desk_wait:
    xor ah, ah
    int 0x16
    cmp al, '1'
    je .dk_info
    cmp al, '2'
    je do_game
    cmp al, '3'
    je .dk_color
    cmp al, '4'
    je .dk_shell
    cmp al, '5'
    je do_reboot
    cmp al, 27              /* Echap */
    je .dk_shell
    jmp .desk_wait

.dk_info:
    call draw_shell_screen
    jmp do_info
.dk_color:
    jmp do_color
.dk_shell:
    call draw_shell_screen
    jmp shell_loop

/* ==================== MINI-JEU : VEKTOR DODGE ==================== */

do_game:
    /* Initialisation */
    mov byte ptr [g_px], 39
    mov byte ptr [g_ox], 20
    mov byte ptr [g_oy], 2
    mov byte ptr [g_ox2], 55
    mov byte ptr [g_oy2], 10
    mov word ptr [g_score], 0

    /* Masquer le curseur */
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

.g_frame:
    /* Effacer zone de jeu (lignes 1..23) */
    mov ax, 0x0600
    mov bh, 0x07
    mov cx, 0x0100
    mov dx, 0x174F
    int 0x10

    call draw_top_bar

    /* Bandeau score en ligne 24 */
    mov ax, 0x0600
    mov bh, 0x1F
    mov cx, 0x1800
    mov dx, 0x184F
    int 0x10
    mov dh, 24
    mov dl, 0
    call set_cursor
    mov bl, 0x1F
    mov si, offset str_game_bar
    call print_color
    mov ax, word ptr [g_score]
    call print_u16

    /* Dessiner obstacle 1 (###) */
    mov dh, byte ptr [g_oy]
    mov dl, byte ptr [g_ox]
    call set_cursor
    mov bl, 0x0C
    mov si, offset str_obs
    call print_color

    /* Dessiner obstacle 2 (###) */
    mov dh, byte ptr [g_oy2]
    mov dl, byte ptr [g_ox2]
    call set_cursor
    mov bl, 0x0E
    mov si, offset str_obs
    call print_color

    /* Dessiner joueur (A) en ligne 22 */
    mov dh, 22
    mov dl, byte ptr [g_px]
    call set_cursor
    mov bl, 0x0A
    mov si, offset str_ship
    call print_color

    /* Lecture clavier non bloquante */
    mov ah, 0x01
    int 0x16
    jz .g_no_key
    xor ah, ah
    int 0x16
    cmp al, 27
    je .g_exit
    cmp al, 'q'
    je .g_left
    cmp al, 'a'
    je .g_left
    cmp ah, 0x4B            /* Flèche gauche */
    je .g_left
    cmp al, 'd'
    je .g_right
    cmp ah, 0x4D            /* Flèche droite */
    je .g_right
    jmp .g_no_key
.g_left:
    cmp byte ptr [g_px], 2
    jbe .g_no_key
    sub byte ptr [g_px], 3
    jmp .g_no_key
.g_right:
    cmp byte ptr [g_px], 73
    jae .g_no_key
    add byte ptr [g_px], 3

.g_no_key:
    /* Pause ~1 tick BIOS (~55 ms) */
    xor ah, ah
    int 0x1A
    mov bx, dx
.g_wait_tick:
    xor ah, ah
    int 0x1A
    cmp dx, bx
    je .g_wait_tick

    /* Avancer obstacles */
    inc byte ptr [g_oy]
    cmp byte ptr [g_oy], 23
    jb .g_chk2
    mov byte ptr [g_oy], 2
    inc word ptr [g_score]
    /* Nouvelle position X pseudo-aléatoire avec tick DX */
    mov al, dl
    and al, 63
    add al, 5
    mov byte ptr [g_ox], al

.g_chk2:
    inc byte ptr [g_oy2]
    cmp byte ptr [g_oy2], 23
    jb .g_coll
    mov byte ptr [g_oy2], 2
    inc word ptr [g_score]
    mov al, dl
    xor al, 0x2A
    and al, 63
    add al, 6
    mov byte ptr [g_ox2], al

.g_coll:
    /* Collision obstacle 1 */
    cmp byte ptr [g_oy], 22
    jne .g_coll2
    mov al, byte ptr [g_px]
    sub al, byte ptr [g_ox]
    cmp al, 5
    jb .g_over
    cmp al, 253             /* -3 en non-signé */
    ja .g_over
.g_coll2:
    cmp byte ptr [g_oy2], 22
    jne .g_frame
    mov al, byte ptr [g_px]
    sub al, byte ptr [g_ox2]
    cmp al, 5
    jb .g_over
    cmp al, 253
    ja .g_over
    jmp .g_frame

.g_over:
    mov dh, 11
    mov dl, 20
    call set_cursor
    mov bl, 0x4F
    mov si, offset str_game_over
    call print_color
    xor ah, ah
    int 0x16

.g_exit:
    /* Restaurer curseur */
    mov ah, 0x01
    mov cx, 0x0607
    int 0x10
    call draw_shell_screen
    jmp shell_loop

/* ==================== ROUTINES AFFICHAGE ==================== */

draw_shell_screen:
    mov ax, 0x0600
    mov bh, 0x07
    xor cx, cx
    mov dx, 0x184F
    int 0x10

    call draw_top_bar
    call draw_bottom_bar

    mov dh, 2
    mov dl, 0
    call set_cursor
    mov bl, byte ptr [accent_attr]
    mov si, offset str_banner
    call print_color

    mov bl, 0x07
    mov si, offset str_welcome
    call print_color
    ret

clear_bg_blue:
    mov ax, 0x0600
    mov bh, 0x19
    xor cx, cx
    mov dx, 0x184F
    int 0x10
    ret

draw_top_bar:
    mov ax, 0x0600
    mov bh, byte ptr [bar_attr]
    mov cx, 0x0000
    mov dx, 0x004F
    int 0x10
    mov dh, 0
    mov dl, 1
    call set_cursor
    mov bl, byte ptr [bar_attr]
    mov si, offset str_topbar
    call print_color
    ret

draw_bottom_bar:
    mov ax, 0x0600
    mov bh, byte ptr [bar_attr]
    mov cx, 0x1800
    mov dx, 0x184F
    int 0x10
    mov dh, 24
    mov dl, 1
    call set_cursor
    mov bl, byte ptr [bar_attr]
    mov si, offset str_botbar
    call print_color
    ret

/* draw_box : DH=row, DL=col, CH=h, CL=w, BH=attr */
draw_box:
    push ax
    push cx
    push dx
    mov ax, 0x0600
    /* CX = haut-gauche, DX = bas-droite */
    mov ah, dh
    add ah, ch
    dec ah
    mov al, dl
    add al, cl
    dec al
    mov ch, dh
    mov cl, dl
    mov dh, ah
    mov dl, al
    mov ax, 0x0600
    int 0x10
    pop dx
    pop cx
    pop ax
    ret

set_cursor:
    push ax
    push bx
    mov ah, 0x02
    xor bh, bh
    int 0x10
    pop bx
    pop ax
    ret

putc:
    push ax
    push bx
    mov ah, 0x0E
    xor bh, bh
    mov bl, 0x0F
    int 0x10
    pop bx
    pop ax
    ret

print_nl:
    push bx
    push si
    mov bl, 0x07
    mov si, offset str_crlf
    call print_color
    pop si
    pop bx
    ret

/* print_color : DS:SI = ASCIIZ, BL = attribut VGA */
print_color:
    push ax
    push bx
    push cx
    push dx
.pc_loop:
    lodsb
    test al, al
    jz .pc_done
    cmp al, 13
    je .pc_tty
    cmp al, 10
    je .pc_tty
    /* Écrire caractère + attribut à la position courante */
    mov ah, 0x09
    xor bh, bh
    mov cx, 1
    int 0x10
    /* Avancer le curseur */
    mov ah, 0x03
    xor bh, bh
    int 0x10
    inc dl
    cmp dl, 80
    jb .pc_set
    xor dl, dl
    inc dh
    cmp dh, 24
    jb .pc_set
    /* Défilement de la zone shell (lignes 1..23) */
    push ax
    push bx
    push cx
    push dx
    mov ax, 0x0601
    mov bh, 0x07
    mov cx, 0x0100
    mov dx, 0x174F
    int 0x10
    pop dx
    pop cx
    pop bx
    pop ax
    mov dh, 23
.pc_set:
    mov ah, 0x02
    xor bh, bh
    int 0x10
    jmp .pc_loop
.pc_tty:
    /* Gérer CR/LF proprement sans écraser la barre du bas */
    push ax
    mov ah, 0x03
    xor bh, bh
    int 0x10
    pop ax
    cmp al, 13
    jne .pc_lf
    xor dl, dl
    jmp .pc_set
.pc_lf:
    inc dh
    cmp dh, 24
    jb .pc_set
    push ax
    push bx
    push cx
    push dx
    mov ax, 0x0601
    mov bh, 0x07
    mov cx, 0x0100
    mov dx, 0x174F
    int 0x10
    pop dx
    pop cx
    pop bx
    pop ax
    mov dh, 23
    jmp .pc_set
.pc_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

/* read_line : ES:DI = buffer, CX = max chars */
read_line:
    push ax
    push bx
    push cx
    push di
    xor bx, bx              /* longueur courante */
.rl_key:
    xor ah, ah
    int 0x16
    cmp al, 13              /* Entrée */
    je .rl_done
    cmp al, 8               /* Backspace */
    je .rl_bs
    cmp al, 32
    jb .rl_key
    cmp al, 126
    ja .rl_key
    cmp bx, cx
    jae .rl_key
    /* Convertir majuscules -> minuscules */
    cmp al, 'A'
    jb .rl_store
    cmp al, 'Z'
    ja .rl_store
    add al, 32
.rl_store:
    mov byte ptr [di + bx], al
    inc bx
    call putc
    jmp .rl_key
.rl_bs:
    test bx, bx
    jz .rl_key
    dec bx
    mov al, 8
    call putc
    mov al, ' '
    call putc
    mov al, 8
    call putc
    jmp .rl_key
.rl_done:
    mov byte ptr [di + bx], 0
    call print_nl
    pop di
    pop cx
    pop bx
    pop ax
    ret

/* streq : compare DS:SI et DS:DI, CF=1 si égales */
streq:
    push ax
    push si
    push di
.se_loop:
    mov al, byte ptr [si]
    cmp al, byte ptr [di]
    jne .se_no
    test al, al
    jz .se_yes
    inc si
    inc di
    jmp .se_loop
.se_yes:
    stc
    jmp .se_end
.se_no:
    clc
.se_end:
    pop di
    pop si
    pop ax
    ret

/* print_u16 : affiche AX en décimal */
print_u16:
    push ax
    push bx
    push cx
    push dx
    xor cx, cx
    mov bx, 10
.pu_div:
    xor dx, dx
    div bx
    push dx
    inc cx
    test ax, ax
    jnz .pu_div
.pu_out:
    pop ax
    add al, '0'
    call putc
    loop .pu_out
    pop dx
    pop cx
    pop bx
    pop ax
    ret

/* print_hex8 : affiche AL en hexadécimal (2 chiffres) */
print_hex8:
    push ax
    push bx
    mov bl, al
    shr al, 4
    call .ph_nib
    mov al, bl
    and al, 0x0F
    call .ph_nib
    pop bx
    pop ax
    ret
.ph_nib:
    cmp al, 10
    jb .ph_d
    add al, 'A' - 10
    jmp putc
.ph_d:
    add al, '0'
    jmp putc

/* detect_cpu : récupère la chaîne vendeur CPUID (12 octets) */
detect_cpu:
    pushfd
    pop eax
    mov ecx, eax
    xor eax, 0x00200000
    push eax
    popfd
    pushfd
    pop eax
    push ecx
    popfd
    xor eax, ecx
    jz .no_cpuid
    xor eax, eax
    cpuid
    mov dword ptr [cpu_vendor], ebx
    mov dword ptr [cpu_vendor + 4], edx
    mov dword ptr [cpu_vendor + 8], ecx
    mov byte ptr [cpu_vendor + 12], 0
.no_cpuid:
    ret

/* ==================== DONNÉES ==================== */

boot_drive:   .byte 0x80
base_mem_kb:  .word 640
ext_mem_mb:   .word 0
theme_idx:    .byte 0
bar_attr:     .byte 0x1F
accent_attr:  .byte 0x0B

g_px:         .byte 39
g_ox:         .byte 20
g_oy:         .byte 2
g_ox2:        .byte 55
g_oy2:        .byte 10
g_score:      .word 0

cpu_vendor:   .asciz "x86-Inconnu "
cmd_buf:      .space 64, 0

str_topbar:   .asciz "VektorOS Core 1.0  |  Noyau x86 Reel (BIOS/USB)  |  Tapez 'bureau' ou 'aide'"
str_botbar:   .asciz "[Demarrer: bureau]  [Jeu: jeu]  [Infos: info]  [Redemarrer: reboot]"

str_banner:
    .ascii "  __   __   _   _            ___  ___   ___              \r\n"
    .ascii "  \\ \\ / /__| |_| |_ ___ _ _ / _ \\/ __| / __|___ _ _ ___  \r\n"
    .ascii "   \\ V / -_) / /  _/ _ \\ '_| (_) \\__ \\| (__/ _ \\ '_/ -_) \r\n"
    .ascii "    \\_/\\___|_\\_\\\\__\\___/_|  \\___/|___/ \\___\\___/_| \\___| \r\n\0"

str_welcome:
    .ascii "\r\n  Bienvenue sur VektorOS Core 1.0 - demarre directement sur votre PC !\r\n"
    .ascii "  Tapez 'aide' pour les commandes, 'bureau' pour le menu, 'jeu' pour jouer.\r\n\r\n\0"

str_crlf:     .asciz "\r\n"
str_prompt:   .asciz "vektor@pc> "
str_unknown:  .asciz "Commande inconnue. Tapez 'aide'.\r\n"
str_theme_ok: .asciz "Theme de couleur mis a jour !\r\n"

str_help:
    .ascii "  Commandes disponibles :\r\n"
    .ascii "    aide / help  - Afficher cette liste\r\n"
    .ascii "    bureau       - Ouvrir le menu Bureau VektorOS\r\n"
    .ascii "    info         - Afficher CPU, RAM et lecteur de boot\r\n"
    .ascii "    heure        - Lire l'horloge materielle RTC (BIOS)\r\n"
    .ascii "    jeu          - Lancer le mini-jeu Vektor Dodge\r\n"
    .ascii "    couleur      - Changer le theme de couleur\r\n"
    .ascii "    clear / cls  - Effacer l'ecran\r\n"
    .ascii "    apropos      - A propos & version Gaming (Steam/GTA/Fortnite)\r\n"
    .ascii "    reboot       - Redemarrer le PC\r\n"
    .ascii "    eteindre     - Eteindre le PC (APM)\r\n\0"

str_info_hdr:  .asciz "  === Informations materiel ===\r\n"
str_info_cpu:  .asciz "  CPU Vendeur : "
str_info_ram:  .asciz "  RAM totale  : ~"
str_info_ram2: .asciz " Mo  (Base: "
str_info_kb:   .asciz " Ko)\r\n"
str_info_drv:  .asciz "  Lecteur USB : 0x"
str_info_mode: .asciz "  Mode boot   : BIOS Legacy x86 (16-bit Real Mode)\r\n"

str_time_lbl:  .asciz "  Heure RTC   : "
str_time_err:  .asciz "RTC indisponible.\r\n"

str_about:
    .ascii "  VektorOS Core 1.0 - Noyau autonome ecrit en Assembleur x86 & C (UEFI).\r\n"
    .ascii "  Pour lancer Steam, Minecraft, GTA V, Fortnite et MotoGP 26 avec un vrai\r\n"
    .ascii "  bureau Windows-like installable sur SSD, utilisez le kit 'VektorOS 26.1\r\n"
    .ascii "  Gaming ISO' (Arch Linux-Zen + KDE Plasma + Ventoy Windows To Go).\r\n\0"

str_reboot:    .asciz "  Redemarrage du PC...\r\n"
str_shutdown:  .asciz "  Arret du PC (APM)... Vous pouvez couper l'alimentation.\r\n"

str_desk_title: .asciz "  Menu Demarrer - VektorOS Core 1.0          "
str_desk_1:     .asciz "[1]  Informations systeme (CPU / RAM)"
str_desk_2:     .asciz "[2]  Lancer le jeu : Vektor Dodge"
str_desk_3:     .asciz "[3]  Changer la couleur du theme"
str_desk_4:     .asciz "[4]  Retour au terminal (Shell)"
str_desk_5:     .asciz "[5]  Redemarrer l'ordinateur"

str_game_bar:   .asciz " VEKTOR DODGE  |  Fleches ou Q/D : bouger  |  Echap : quitter  |  Score: "
str_obs:        .asciz "#####"
str_ship:       .asciz "/A\\"
str_game_over:  .asciz "  GAME OVER ! Appuyez sur une touche...  "

c_aide:     .asciz "aide"
c_help:     .asciz "help"
c_info:     .asciz "info"
c_heure:    .asciz "heure"
c_bureau:   .asciz "bureau"
c_jeu:      .asciz "jeu"
c_couleur:  .asciz "couleur"
c_clear:    .asciz "clear"
c_cls:      .asciz "cls"
c_apropos:  .asciz "apropos"
c_reboot:   .asciz "reboot"
c_eteindre: .asciz "eteindre"
