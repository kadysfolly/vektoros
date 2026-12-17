/* ============================================================================
 * VektorOS Core 1.0 — Noyau UEFI x86_64 (EFI/BOOT/BOOTX64.EFI)
 * Démarre nativement sur tout PC moderne x86_64 UEFI (Secure Boot désactivé)
 * ainsi que dans QEMU (OVMF), VirtualBox (mode EFI) et VMware.
 *
 * Compilation autonome sans gnu-efi ni libc :
 *   gcc -m64 -ffreestanding -nostdlib -fno-builtin -fno-stack-protector \
 *       -mno-red-zone -mabi=ms -fshort-wchar -fpie -mgeneral-regs-only -O2
 *
 * Aucune relocation absolue (100% adressage RIP-relatif).
 * ============================================================================ */

typedef unsigned char      uint8_t;
typedef unsigned short     uint16_t;
typedef unsigned int       uint32_t;
typedef unsigned long long uint64_t;
typedef short              int16_t;
typedef int                int32_t;
typedef uint64_t           UINTN;
typedef uint64_t           EFI_STATUS;
typedef void*              EFI_HANDLE;
typedef void*              EFI_EVENT;
typedef uint16_t           CHAR16;
typedef uint8_t            BOOLEAN;

#define EFI_SUCCESS 0ULL
#define EFIAPI __attribute__((ms_abi))

/* Couleurs UEFI Simple Text Output */
#define EFI_BLACK        0x00
#define EFI_BLUE         0x01
#define EFI_GREEN        0x02
#define EFI_CYAN         0x03
#define EFI_RED          0x04
#define EFI_MAGENTA      0x05
#define EFI_BROWN        0x06
#define EFI_LIGHTGRAY    0x07
#define EFI_DARKGRAY     0x08
#define EFI_LIGHTBLUE    0x09
#define EFI_LIGHTGREEN   0x0A
#define EFI_LIGHTCYAN    0x0B
#define EFI_LIGHTRED     0x0C
#define EFI_LIGHTMAGENTA 0x0D
#define EFI_YELLOW       0x0E
#define EFI_WHITE        0x0F
#define EFI_BG(c)        ((c) << 4)

typedef struct {
    uint64_t Signature;
    uint32_t Revision;
    uint32_t HeaderSize;
    uint32_t CRC32;
    uint32_t Reserved;
} EFI_TABLE_HEADER;

typedef struct {
    uint16_t ScanCode;
    CHAR16   UnicodeChar;
} EFI_INPUT_KEY;

typedef struct {
    uint16_t Year;
    uint8_t  Month;
    uint8_t  Day;
    uint8_t  Hour;
    uint8_t  Minute;
    uint8_t  Second;
    uint8_t  Pad1;
    uint32_t Nanosecond;
    int16_t  TimeZone;
    uint8_t  Daylight;
    uint8_t  Pad2;
} EFI_TIME;

typedef enum {
    EfiResetCold     = 0,
    EfiResetWarm     = 1,
    EfiResetShutdown = 2
} EFI_RESET_TYPE;

struct _EFI_SIMPLE_TEXT_INPUT_PROTOCOL;
typedef struct _EFI_SIMPLE_TEXT_INPUT_PROTOCOL {
    EFI_STATUS (EFIAPI *Reset)(struct _EFI_SIMPLE_TEXT_INPUT_PROTOCOL *This, BOOLEAN Extended);
    EFI_STATUS (EFIAPI *ReadKeyStroke)(struct _EFI_SIMPLE_TEXT_INPUT_PROTOCOL *This, EFI_INPUT_KEY *Key);
    EFI_EVENT  WaitForKey;
} EFI_SIMPLE_TEXT_INPUT_PROTOCOL;

typedef struct {
    int32_t MaxMode;
    int32_t Mode;
    int32_t Attribute;
    int32_t CursorColumn;
    int32_t CursorRow;
    BOOLEAN CursorVisible;
} SIMPLE_TEXT_OUTPUT_MODE;

struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL;
typedef struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL {
    EFI_STATUS (EFIAPI *Reset)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, BOOLEAN Extended);
    EFI_STATUS (EFIAPI *OutputString)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, const CHAR16 *String);
    EFI_STATUS (EFIAPI *TestString)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, const CHAR16 *String);
    EFI_STATUS (EFIAPI *QueryMode)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN ModeNumber, UINTN *Cols, UINTN *Rows);
    EFI_STATUS (EFIAPI *SetMode)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN ModeNumber);
    EFI_STATUS (EFIAPI *SetAttribute)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN Attribute);
    EFI_STATUS (EFIAPI *ClearScreen)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This);
    EFI_STATUS (EFIAPI *SetCursorPosition)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, UINTN Col, UINTN Row);
    EFI_STATUS (EFIAPI *EnableCursor)(struct _EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *This, BOOLEAN Visible);
    SIMPLE_TEXT_OUTPUT_MODE *Mode;
} EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL;

typedef struct {
    EFI_TABLE_HEADER Hdr;
    EFI_STATUS (EFIAPI *GetTime)(EFI_TIME *Time, void *Capabilities);
    void *SetTime;
    void *GetWakeupTime;
    void *SetWakeupTime;
    void *SetVirtualAddressMap;
    void *ConvertPointer;
    void *GetVariable;
    void *GetNextVariableName;
    void *SetVariable;
    void *GetNextHighMonotonicCount;
    void (EFIAPI *ResetSystem)(EFI_RESET_TYPE ResetType, EFI_STATUS ResetStatus, UINTN DataSize, void *ResetData);
} EFI_RUNTIME_SERVICES;

typedef struct {
    EFI_TABLE_HEADER Hdr;
    void *RaiseTPL;                  /* 0  */
    void *RestoreTPL;                /* 1  */
    void *AllocatePages;             /* 2  */
    void *FreePages;                 /* 3  */
    void *GetMemoryMap;              /* 4  */
    void *AllocatePool;              /* 5  */
    void *FreePool;                  /* 6  */
    void *CreateEvent;               /* 7  */
    void *SetTimer;                  /* 8  */
    EFI_STATUS (EFIAPI *WaitForEvent)(UINTN NumberOfEvents, EFI_EVENT *Event, UINTN *Index); /* 9 */
    void *SignalEvent;               /* 10 */
    void *CloseEvent;                /* 11 */
    void *CheckEvent;                /* 12 */
    void *InstallProtocolInterface;  /* 13 */
    void *ReinstallProtocolInterface;/* 14 */
    void *UninstallProtocolInterface;/* 15 */
    void *HandleProtocol;            /* 16 */
    void *Reserved;                  /* 17 */
    void *RegisterProtocolNotify;    /* 18 */
    void *LocateHandle;              /* 19 */
    void *LocateDevicePath;          /* 20 */
    void *InstallConfigurationTable; /* 21 */
    void *LoadImage;                 /* 22 */
    void *StartImage;                /* 23 */
    void *Exit;                      /* 24 */
    void *UnloadImage;               /* 25 */
    void *ExitBootServices;          /* 26 */
    void *GetNextMonotonicCount;     /* 27 */
    EFI_STATUS (EFIAPI *Stall)(UINTN Microseconds); /* 28 */
    EFI_STATUS (EFIAPI *SetWatchdogTimer)(UINTN Timeout, uint64_t WatchdogCode, UINTN DataSize, const CHAR16 *WatchdogData); /* 29 */
} EFI_BOOT_SERVICES;

typedef struct {
    EFI_TABLE_HEADER                 Hdr;
    CHAR16                          *FirmwareVendor;
    uint32_t                         FirmwareRevision;
    uint32_t                         _pad;
    EFI_HANDLE                       ConsoleInHandle;
    EFI_SIMPLE_TEXT_INPUT_PROTOCOL  *ConIn;
    EFI_HANDLE                       ConsoleOutHandle;
    EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *ConOut;
    EFI_HANDLE                       StandardErrorHandle;
    EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL *StdErr;
    EFI_RUNTIME_SERVICES            *RuntimeServices;
    EFI_BOOT_SERVICES               *BootServices;
    UINTN                            NumberOfTableEntries;
    void                            *ConfigurationTable;
} EFI_SYSTEM_TABLE;

/* Contexte global passé par pointeur (aucune relocation de pointeur global) */
typedef struct {
    EFI_SYSTEM_TABLE *st;
    UINTN cols;
    UINTN rows;
    UINTN bar_attr;
    UINTN accent_attr;
    uint32_t theme;
    uint32_t rng;
} VektorCtx;

static void v_puts(VektorCtx *c, const CHAR16 *s) {
    c->st->ConOut->OutputString(c->st->ConOut, s);
}

static void v_attr(VektorCtx *c, UINTN a) {
    c->st->ConOut->SetAttribute(c->st->ConOut, a);
}

static void v_putc(VektorCtx *c, CHAR16 ch) {
    CHAR16 buf[2];
    buf[0] = ch;
    buf[1] = 0;
    c->st->ConOut->OutputString(c->st->ConOut, buf);
}

static void v_puts_ascii(VektorCtx *c, const char *s) {
    CHAR16 buf[65];
    UINTN i = 0;
    while (*s) {
        buf[i++] = (CHAR16)(uint8_t)(*s++);
        if (i == 64) {
            buf[i] = 0;
            v_puts(c, buf);
            i = 0;
        }
    }
    if (i > 0) {
        buf[i] = 0;
        v_puts(c, buf);
    }
}

static void v_put_u64(VektorCtx *c, uint64_t val, int min_digits) {
    CHAR16 tmp[24];
    int n = 0;
    if (val == 0) {
        tmp[n++] = L'0';
    } else {
        while (val > 0 && n < 22) {
            tmp[n++] = (CHAR16)(L'0' + (val % 10ULL));
            val /= 10ULL;
        }
    }
    while (n < min_digits && n < 22) tmp[n++] = L'0';
    CHAR16 out[24];
    for (int i = 0; i < n; i++) out[i] = tmp[n - 1 - i];
    out[n] = 0;
    v_puts(c, out);
}

static int v_streq(const CHAR16 *a, const CHAR16 *b) {
    while (*a && *b) {
        if (*a != *b) return 0;
        a++; b++;
    }
    return (*a == 0 && *b == 0);
}

static void v_fill_row(VektorCtx *c, UINTN row, UINTN attr, const CHAR16 *text) {
    CHAR16 line[161];
    UINTN maxw = c->cols;
    if (maxw > 160) maxw = 160;
    /* Éviter le wrap automatique en dernière colonne de la dernière ligne */
    if (row + 1 >= c->rows && maxw > 1) maxw -= 1;
    UINTN i = 0;
    if (text) {
        while (text[i] && i < maxw) {
            line[i] = text[i];
            i++;
        }
    }
    while (i < maxw) line[i++] = L' ';
    line[i] = 0;
    v_attr(c, attr);
    c->st->ConOut->SetCursorPosition(c->st->ConOut, 0, row);
    v_puts(c, line);
}

static void v_cpuid(uint32_t leaf, uint32_t *a, uint32_t *b, uint32_t *cx, uint32_t *d) {
    __asm__ volatile("cpuid"
        : "=a"(*a), "=b"(*b), "=c"(*cx), "=d"(*d)
        : "a"(leaf), "c"(0));
}

static void v_get_cpu_brand(char out[49]) {
    uint32_t a, b, cx, d;
    v_cpuid(0x80000000U, &a, &b, &cx, &d);
    if (a >= 0x80000004U) {
        uint32_t *p = (uint32_t *)out;
        for (uint32_t i = 0; i < 3; i++) {
            v_cpuid(0x80000002U + i, &p[i*4+0], &p[i*4+1], &p[i*4+2], &p[i*4+3]);
        }
        out[48] = 0;
        return;
    }
    v_cpuid(0, &a, &b, &cx, &d);
    ((uint32_t *)out)[0] = b;
    ((uint32_t *)out)[1] = d;
    ((uint32_t *)out)[2] = cx;
    out[12] = 0;
}

static void v_draw_shell(VektorCtx *c) {
    v_attr(c, EFI_LIGHTGRAY | EFI_BG(EFI_BLACK));
    c->st->ConOut->ClearScreen(c->st->ConOut);
    v_fill_row(c, 0, c->bar_attr,
        L" VektorOS Core 1.0 (UEFI x86_64)  |  Systeme reel sur cle USB  |  'aide' / 'bureau'");
    v_fill_row(c, c->rows - 1, c->bar_attr,
        L" [Demarrer: bureau]  [Jeu: jeu]  [Infos: info]  [Heure: heure]  [Quitter: reboot]");

    c->st->ConOut->SetCursorPosition(c->st->ConOut, 0, 2);
    v_attr(c, c->accent_attr | EFI_BG(EFI_BLACK));
    v_puts(c, L"  __   __   _   _            ___  ___   ___              \r\n");
    v_puts(c, L"  \\ \\ / /__| |_| |_ ___ _ _ / _ \\/ __| / __|___ _ _ ___  \r\n");
    v_puts(c, L"   \\ V / -_) / /  _/ _ \\ '_| (_) \\__ \\| (__/ _ \\ '_/ -_) \r\n");
    v_puts(c, L"    \\_/\\___|_\\_\\\\__\\___/_|  \\___/|___/ \\___\\___/_| \\___| \r\n\r\n");

    v_attr(c, EFI_WHITE | EFI_BG(EFI_BLACK));
    v_puts(c, L"  Bienvenue sur VektorOS Core 1.0 - execute nativement en UEFI 64-bit !\r\n");
    v_attr(c, EFI_LIGHTGRAY | EFI_BG(EFI_BLACK));
    v_puts(c, L"  Tapez 'aide' pour les commandes, 'bureau' pour le menu, 'jeu' pour jouer.\r\n\r\n");
}

static EFI_INPUT_KEY v_wait_key(VektorCtx *c) {
    EFI_INPUT_KEY key;
    UINTN idx = 0;
    EFI_EVENT ev = c->st->ConIn->WaitForKey;
    while (1) {
        c->st->BootServices->WaitForEvent(1, &ev, &idx);
        if (c->st->ConIn->ReadKeyStroke(c->st->ConIn, &key) == EFI_SUCCESS) {
            return key;
        }
    }
}

static void v_read_line(VektorCtx *c, CHAR16 *buf, UINTN maxlen) {
    UINTN len = 0;
    c->st->ConOut->EnableCursor(c->st->ConOut, 1);
    while (1) {
        EFI_INPUT_KEY k = v_wait_key(c);
        if (k.UnicodeChar == L'\r' || k.UnicodeChar == L'\n') {
            buf[len] = 0;
            v_puts(c, L"\r\n");
            return;
        } else if (k.UnicodeChar == 0x08) {
            if (len > 0) {
                len--;
                v_puts(c, L"\b \b");
            }
        } else if (k.UnicodeChar >= 32 && k.UnicodeChar < 127 && len + 1 < maxlen) {
            CHAR16 ch = k.UnicodeChar;
            if (ch >= L'A' && ch <= L'Z') ch = (CHAR16)(ch + 32);
            buf[len++] = ch;
            v_putc(c, ch);
        }
    }
}

static uint32_t v_rand(VektorCtx *c) {
    c->rng = c->rng * 1664525U + 1013904223U;
    return c->rng >> 16;
}

static void cmd_info(VektorCtx *c) {
    char brand[49];
    v_get_cpu_brand(brand);
    const char *bp = brand;
    while (*bp == ' ') bp++;

    v_attr(c, c->accent_attr | EFI_BG(EFI_BLACK));
    v_puts(c, L"  === Informations materiel (UEFI x86_64) ===\r\n");
    v_attr(c, EFI_LIGHTGRAY | EFI_BG(EFI_BLACK));
    v_puts(c, L"  Processeur : ");
    v_attr(c, EFI_WHITE | EFI_BG(EFI_BLACK));
    v_puts_ascii(c, bp);
    v_puts(c, L"\r\n");

    v_attr(c, EFI_LIGHTGRAY | EFI_BG(EFI_BLACK));
    v_puts(c, L"  Firmware   : ");
    v_attr(c, EFI_WHITE | EFI_BG(EFI_BLACK));
    if (c->st->FirmwareVendor) v_puts(c, c->st->FirmwareVendor);
    v_puts(c, L" (UEFI ");
    v_put_u64(c, c->st->Hdr.Revision >> 16, 1);
    v_putc(c, L'.');
    v_put_u64(c, c->st->Hdr.Revision & 0xFFFF, 1);
    v_puts(c, L")\r\n");

    v_attr(c, EFI_LIGHTGRAY | EFI_BG(EFI_BLACK));
    v_puts(c, L"  Console    : ");
    v_put_u64(c, c->cols, 1);
    v_putc(c, L'x');
    v_put_u64(c, c->rows, 1);
    v_puts(c, L" caracteres\r\n");
    v_puts(c, L"  Mode boot  : UEFI 64-bit natif (EFI/BOOT/BOOTX64.EFI)\r\n");
}

static void cmd_time(VektorCtx *c) {
    EFI_TIME t;
    if (c->st->RuntimeServices->GetTime(&t, (void *)0) != EFI_SUCCESS) {
        v_attr(c, EFI_LIGHTRED | EFI_BG(EFI_BLACK));
        v_puts(c, L"  Impossible de lire l'horloge RTC.\r\n");
        return;
    }
    v_attr(c, EFI_LIGHTGRAY | EFI_BG(EFI_BLACK));
    v_puts(c, L"  Horloge RTC : ");
    v_attr(c, EFI_WHITE | EFI_BG(EFI_BLACK));
    v_put_u64(c, t.Hour, 2); v_putc(c, L':');
    v_put_u64(c, t.Minute, 2); v_putc(c, L':');
    v_put_u64(c, t.Second, 2); v_puts(c, L"  -  ");
    v_put_u64(c, t.Day, 2); v_putc(c, L'/');
    v_put_u64(c, t.Month, 2); v_putc(c, L'/');
    v_put_u64(c, t.Year, 4);
    v_puts(c, L"\r\n");
}

static void cmd_color(VektorCtx *c) {
    c->theme = (c->theme + 1U) & 3U;
    if (c->theme == 0) { c->bar_attr = EFI_WHITE | EFI_BG(EFI_BLUE);    c->accent_attr = EFI_LIGHTCYAN; }
    if (c->theme == 1) { c->bar_attr = EFI_WHITE | EFI_BG(EFI_GREEN);   c->accent_attr = EFI_LIGHTGREEN; }
    if (c->theme == 2) { c->bar_attr = EFI_WHITE | EFI_BG(EFI_MAGENTA); c->accent_attr = EFI_LIGHTMAGENTA; }
    if (c->theme == 3) { c->bar_attr = EFI_WHITE | EFI_BG(EFI_RED);     c->accent_attr = EFI_LIGHTRED; }
    v_draw_shell(c);
    v_attr(c, EFI_LIGHTGREEN | EFI_BG(EFI_BLACK));
    v_puts(c, L"  Theme de couleur mis a jour !\r\n");
}

static void cmd_game(VektorCtx *c) {
    UINTN w = c->cols > 80 ? 80 : c->cols;
    UINTN h = c->rows > 25 ? 25 : c->rows;
    if (w < 40 || h < 12) return;

    int px = (int)(w / 2);
    int ox[3];
    int oy[3];
    for (int i = 0; i < 3; i++) {
        ox[i] = 4 + (int)(v_rand(c) % (uint32_t)(w - 10));
        oy[i] = 2 + i * 6;
    }
    uint64_t score = 0;
    int alive = 1;

    c->st->ConOut->EnableCursor(c->st->ConOut, 0);

    while (alive) {
        v_attr(c, EFI_LIGHTGRAY | EFI_BG(EFI_BLACK));
        c->st->ConOut->ClearScreen(c->st->ConOut);
        v_fill_row(c, 0, c->bar_attr,
            L" VEKTOR DODGE (UEFI)  |  Fleches ou Q/D : bouger  |  Echap : quitter");

        c->st->ConOut->SetCursorPosition(c->st->ConOut, 2, h - 1);
        v_attr(c, EFI_YELLOW | EFI_BG(EFI_BLACK));
        v_puts(c, L"Score : ");
        v_put_u64(c, score, 1);

        for (int i = 0; i < 3; i++) {
            if (oy[i] >= 1 && (UINTN)oy[i] < h - 1) {
                c->st->ConOut->SetCursorPosition(c->st->ConOut, (UINTN)ox[i], (UINTN)oy[i]);
                v_attr(c, (i == 0 ? EFI_LIGHTRED : i == 1 ? EFI_YELLOW : EFI_LIGHTMAGENTA) | EFI_BG(EFI_BLACK));
                v_puts(c, L"#####");
            }
        }

        c->st->ConOut->SetCursorPosition(c->st->ConOut, (UINTN)px, h - 3);
        v_attr(c, EFI_LIGHTGREEN | EFI_BG(EFI_BLACK));
        v_puts(c, L"/A\\");

        EFI_INPUT_KEY k;
        while (c->st->ConIn->ReadKeyStroke(c->st->ConIn, &k) == EFI_SUCCESS) {
            if (k.ScanCode == 0x17) { alive = -1; break; }
            if (k.ScanCode == 0x04 || k.UnicodeChar == L'q' || k.UnicodeChar == L'a') {
                px -= 3; if (px < 1) px = 1;
            }
            if (k.ScanCode == 0x03 || k.UnicodeChar == L'd') {
                px += 3; if (px > (int)w - 5) px = (int)w - 5;
            }
        }
        if (alive < 0) break;

        for (int i = 0; i < 3; i++) {
            oy[i]++;
            if ((UINTN)oy[i] == h - 3) {
                if (px + 2 >= ox[i] && px <= ox[i] + 4) {
                    alive = 0;
                }
            }
            if ((UINTN)oy[i] >= h - 1) {
                oy[i] = 1;
                ox[i] = 2 + (int)(v_rand(c) % (uint32_t)(w - 8));
                score++;
            }
        }

        c->st->BootServices->Stall(55000);
    }

    if (alive == 0) {
        c->st->ConOut->SetCursorPosition(c->st->ConOut, (w > 42 ? (w - 42) / 2 : 0), h / 2);
        v_attr(c, EFI_WHITE | EFI_BG(EFI_RED));
        v_puts(c, L"  GAME OVER ! Appuyez sur une touche...  ");
        v_wait_key(c);
    }

    c->st->ConOut->EnableCursor(c->st->ConOut, 1);
    v_draw_shell(c);
}

static void cmd_desktop(VektorCtx *c) {
    v_attr(c, EFI_WHITE | EFI_BG(EFI_BLUE));
    c->st->ConOut->ClearScreen(c->st->ConOut);
    v_fill_row(c, 0, c->bar_attr,
        L" VektorOS Core 1.0  |  Bureau UEFI 64-bit  |  Choisissez 1..6 ou Echap");

    UINTN left = c->cols > 54 ? (c->cols - 54) / 2 : 1;
    UINTN top = c->rows > 16 ? (c->rows - 14) / 2 : 2;

    for (UINTN r = 0; r < 13; r++) {
        c->st->ConOut->SetCursorPosition(c->st->ConOut, left, top + r);
        v_attr(c, (r == 0) ? (EFI_WHITE | EFI_BG(EFI_DARKGRAY)) : (EFI_BLACK | EFI_BG(EFI_LIGHTGRAY)));
        v_puts(c, L"                                                      ");
    }
    c->st->ConOut->SetCursorPosition(c->st->ConOut, left + 2, top);
    v_attr(c, EFI_WHITE | EFI_BG(EFI_DARKGRAY));
    v_puts(c, L"Menu Demarrer - VektorOS Core 1.0 (UEFI)");

    v_attr(c, EFI_BLACK | EFI_BG(EFI_LIGHTGRAY));
    c->st->ConOut->SetCursorPosition(c->st->ConOut, left + 3, top + 2);
    v_puts(c, L"[1]  Informations systeme (CPU / Firmware)");
    c->st->ConOut->SetCursorPosition(c->st->ConOut, left + 3, top + 4);
    v_puts(c, L"[2]  Horloge materielle (RTC)");
    c->st->ConOut->SetCursorPosition(c->st->ConOut, left + 3, top + 6);
    v_puts(c, L"[3]  Lancer le jeu : Vektor Dodge");
    c->st->ConOut->SetCursorPosition(c->st->ConOut, left + 3, top + 8);
    v_puts(c, L"[4]  Changer le theme de couleur");
    c->st->ConOut->SetCursorPosition(c->st->ConOut, left + 3, top + 10);
    v_puts(c, L"[5]  Retour au terminal (Shell)");
    c->st->ConOut->SetCursorPosition(c->st->ConOut, left + 3, top + 11);
    v_puts(c, L"[6]  Redemarrer le PC");

    v_fill_row(c, c->rows - 1, c->bar_attr,
        L" [VektorOS]  Session Live USB active  |  Appuyez sur une touche 1..6");

    while (1) {
        EFI_INPUT_KEY k = v_wait_key(c);
        if (k.UnicodeChar == L'1') { v_draw_shell(c); cmd_info(c); return; }
        if (k.UnicodeChar == L'2') { v_draw_shell(c); cmd_time(c); return; }
        if (k.UnicodeChar == L'3') { cmd_game(c); return; }
        if (k.UnicodeChar == L'4') { cmd_color(c); return; }
        if (k.UnicodeChar == L'5' || k.ScanCode == 0x17) { v_draw_shell(c); return; }
        if (k.UnicodeChar == L'6') {
            c->st->RuntimeServices->ResetSystem(EfiResetCold, EFI_SUCCESS, 0, (void *)0);
        }
    }
}

EFI_STATUS EFIAPI efi_main(EFI_HANDLE ImageHandle, EFI_SYSTEM_TABLE *SystemTable) {
    (void)ImageHandle;

    /* Désactiver le watchdog UEFI de 5 minutes */
    if (SystemTable->BootServices && SystemTable->BootServices->SetWatchdogTimer) {
        SystemTable->BootServices->SetWatchdogTimer(0, 0, 0, (const CHAR16 *)0);
    }

    VektorCtx ctx;
    ctx.st = SystemTable;
    ctx.cols = 80;
    ctx.rows = 25;
    ctx.bar_attr = EFI_WHITE | EFI_BG(EFI_BLUE);
    ctx.accent_attr = EFI_LIGHTCYAN;
    ctx.theme = 0;
    ctx.rng = 0x564B5452U;

    SystemTable->ConIn->Reset(SystemTable->ConIn, 0);
    SystemTable->ConOut->Reset(SystemTable->ConOut, 0);

    /* Choisir le meilleur mode texte (jusqu'à 120x40) */
    if (SystemTable->ConOut->Mode) {
        UINTN c = 0, r = 0;
        if (SystemTable->ConOut->QueryMode(SystemTable->ConOut,
                (UINTN)SystemTable->ConOut->Mode->Mode, &c, &r) == EFI_SUCCESS && c >= 40 && r >= 15) {
            ctx.cols = c;
            ctx.rows = r;
        }
    }

    /* Graine RNG depuis l'horloge RTC */
    EFI_TIME t;
    if (SystemTable->RuntimeServices && SystemTable->RuntimeServices->GetTime(&t, (void *)0) == EFI_SUCCESS) {
        ctx.rng ^= ((uint32_t)t.Second << 16) ^ ((uint32_t)t.Minute << 8) ^ t.Nanosecond;
    }

    v_draw_shell(&ctx);

    CHAR16 cmd[64];
    while (1) {
        v_attr(&ctx, ctx.accent_attr | EFI_BG(EFI_BLACK));
        v_puts(&ctx, L"vektor@uefi> ");
        v_attr(&ctx, EFI_WHITE | EFI_BG(EFI_BLACK));
        v_read_line(&ctx, cmd, 64);

        if (cmd[0] == 0) continue;

        if (v_streq(cmd, L"aide") || v_streq(cmd, L"help")) {
            v_attr(&ctx, EFI_WHITE | EFI_BG(EFI_BLACK));
            v_puts(&ctx,
                L"  Commandes disponibles :\r\n"
                L"    aide / help  - Afficher cette liste\r\n"
                L"    bureau       - Ouvrir le menu Bureau VektorOS\r\n"
                L"    info         - Afficher CPU (CPUID), firmware UEFI et console\r\n"
                L"    heure        - Lire l'horloge materielle RTC\r\n"
                L"    jeu          - Lancer le mini-jeu Vektor Dodge\r\n"
                L"    couleur      - Changer le theme de couleur\r\n"
                L"    clear / cls  - Effacer l'ecran\r\n"
                L"    apropos      - A propos & version Gaming (Steam/GTA/Fortnite)\r\n"
                L"    reboot       - Redemarrer le PC\r\n"
                L"    eteindre     - Eteindre le PC\r\n");
        } else if (v_streq(cmd, L"info")) {
            cmd_info(&ctx);
        } else if (v_streq(cmd, L"heure")) {
            cmd_time(&ctx);
        } else if (v_streq(cmd, L"bureau")) {
            cmd_desktop(&ctx);
        } else if (v_streq(cmd, L"jeu")) {
            cmd_game(&ctx);
        } else if (v_streq(cmd, L"couleur")) {
            cmd_color(&ctx);
        } else if (v_streq(cmd, L"clear") || v_streq(cmd, L"cls")) {
            v_draw_shell(&ctx);
        } else if (v_streq(cmd, L"apropos")) {
            v_attr(&ctx, EFI_YELLOW | EFI_BG(EFI_BLACK));
            v_puts(&ctx,
                L"  VektorOS Core 1.0 - Noyau autonome UEFI x86_64 & BIOS.\r\n"
                L"  Pour installer un OS complet avec Steam, Minecraft, GTA V, Fortnite\r\n"
                L"  et MotoGP 26, utilisez le kit 'VektorOS 26.1 Gaming ISO' (Linux-Zen\r\n"
                L"  + KDE Plasma + installateur PC + Ventoy Windows 11 To Go).\r\n");
        } else if (v_streq(cmd, L"reboot")) {
            v_puts(&ctx, L"  Redemarrage du PC...\r\n");
            SystemTable->BootServices->Stall(400000);
            SystemTable->RuntimeServices->ResetSystem(EfiResetCold, EFI_SUCCESS, 0, (void *)0);
        } else if (v_streq(cmd, L"eteindre")) {
            v_puts(&ctx, L"  Arret du PC...\r\n");
            SystemTable->BootServices->Stall(400000);
            SystemTable->RuntimeServices->ResetSystem(EfiResetShutdown, EFI_SUCCESS, 0, (void *)0);
        } else {
            v_attr(&ctx, EFI_LIGHTRED | EFI_BG(EFI_BLACK));
            v_puts(&ctx, L"  Commande inconnue. Tapez 'aide'.\r\n");
        }
    }

    return EFI_SUCCESS;
}
