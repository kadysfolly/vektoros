# ==============================================================================
# windows-to-go-optimize.ps1 — Optimisation de Windows 11 To Go (USB Gaming)
# À lancer en Administrateur (pour Fortnite / GTA Online sur clé USB)
# ==============================================================================

Write-Host "=== VektorOS — Optimisation Windows To Go Gaming ===" -ForegroundColor Cyan

powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 2>$null
powercfg -setactive SCHEME_MIN
Write-Host "[OK] Plan d'alimentation Performances activé"

New-ItemProperty -Path "HKCU:\Software\Microsoft\GameBar" -Name "AutoGameModeEnabled" -Value 1 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" -Name "HwSchMode" -Value 2 -PropertyType DWord -Force | Out-Null
Write-Host "[OK] Mode Jeu & HAGS activés (redémarrage requis)"

Stop-Service "WSearch" -ErrorAction SilentlyContinue
Set-Service "WSearch" -StartupType Disabled -ErrorAction SilentlyContinue
Stop-Service "SysMain" -ErrorAction SilentlyContinue
Set-Service "SysMain" -StartupType Disabled -ErrorAction SilentlyContinue
Write-Host "[OK] SysMain et Windows Search désactivés (clé USB préservée)"

# Décommentez pour installer automatiquement vos lanceurs via winget :
# winget install --id Valve.Steam -e --silent
# winget install --id EpicGames.EpicGamesLauncher -e --silent
# winget install --id PrismLauncher.PrismLauncher -e --silent
# winget install --id Discord.Discord -e --silent

Write-Host "Terminé ! Utilisez un SSD externe NVMe USB-C pour GTA V et Fortnite."
