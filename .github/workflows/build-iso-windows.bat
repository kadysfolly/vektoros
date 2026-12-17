@echo off
chcp 65001 >nul
title VektorOS 26.1 - Constructeur d'ISO (Windows via Docker)
echo ====================================================================
echo   VektorOS 26.1 Gaming - Creation de la vraie image ISO bootable
echo ====================================================================
echo.
echo Prerequis : Docker Desktop installe et demarre (avec WSL2).
echo Telechargement : https://www.docker.com/products/docker-desktop/
echo.

where docker >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERREUR] Docker n'est pas installe ou pas dans le PATH.
    echo Installez Docker Desktop, ou utilisez la methode GitHub Actions
    echo (voir INSTALLER-SUR-PC.md) qui ne demande aucune installation !
    pause
    exit /b 1
)

if not exist out mkdir out
echo [1/2] Construction de l'environnement de compilation...
docker build -t vektoros-builder .
if %errorlevel% neq 0 (
    echo [ERREUR] Echec du build Docker.
    pause
    exit /b 1
)

echo [2/2] Compilation de vektoros-26.1-gaming-x86_64.iso (15-25 min)...
docker run --rm --privileged -v "%cd%\out:/out" vektoros-builder
if %errorlevel% neq 0 (
    echo [ERREUR] Echec de la generation de l'ISO.
    pause
    exit /b 1
)

echo.
echo [OK] Votre ISO est prete dans le dossier "out\" !
echo Gravez-la sur votre cle USB avec Rufus (https://rufus.ie) ou Ventoy.
explorer out
pause
