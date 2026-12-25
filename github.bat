@echo off
REM ==================================================
REM GitHub Automation Script (github.bat)
REM Automatizace Git operaci pro GitHub.
REM Usage: github.bat [flag] [argument]
REM ==================================================
setlocal

REM --- Argument Handling ---
if "%~1" == "" goto usage

set "flag=%~1"
set "arg=%~2"

if /i "%flag%"=="--pull" goto do_pull
if /i "%flag%"=="--push" goto do_push
if /i "%flag%"=="--status" goto do_status
if /i "%flag%"=="--checkout" goto do_checkout

echo [ERROR] Neznama vlajka: %~1
goto usage

REM --- Pomocne rutiny ---

REM Zjisti nazev aktualni vetve a ulozi ho do curbranch
:get_branch
for /f "delims=" %%b in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set "curbranch=%%b"
exit /b 0

REM Overi, ze repozitar ma aspon jeden commit
:check_commits
git rev-parse --verify HEAD >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Repozitar jeste neobsahuje zadny commit.
    echo.
    echo Zaloz prvni commit a nastav remote repozitar,
    echo potom to zkus znovu.
    exit /b 1
)
exit /b 0

REM Overi, ze je nastaveny remote origin
:check_remote
git remote get-url origin >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Repozitar nema nastaveny remote "origin".
    echo.
    echo Vytvor repozitar na GitHubu a pridej remote,
    echo nebo zavolaj: gh repo create
    exit /b 1
)
exit /b 0

REM --- Pull: fetch vsech vetvi + pull aktualni vetve ---
:do_pull
call :check_commits
if errorlevel 1 goto end
call :check_remote
if errorlevel 1 goto end
call :get_branch
echo [INFO] Stahuji remote vetve...
git fetch origin --prune
set "upstream="
for /f "delims=" %%u in ('git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2^>nul') do set "upstream=%%u"
if not defined upstream (
    echo [ERROR] Vetev "%curbranch%" zatim existuje jen lokalne.
    echo.
    echo Pouzij: github.bat --push
    goto end
)
echo [INFO] Tahnu zmeny vetve "%curbranch%"...
git pull
goto end

REM --- Push: odesle aktualni vetev na GitHub (nie main!) ---
:do_push
call :check_commits
if errorlevel 1 goto end
call :check_remote
if errorlevel 1 goto end
call :get_branch
if /i "%curbranch%"=="main" goto protected_branch
if /i "%curbranch%"=="master" goto protected_branch
echo [INFO] Odesilam vetev "%curbranch%" na GitHub...
git push -u origin "%curbranch%"
goto end

:protected_branch
echo [ERROR] Vetev "%curbranch%" je chranena - pushovat se do ni neda.
echo.
echo Vytvor si vlastni vetev a pokracuj:
echo     github.bat --checkout -b moje-vetev
echo Potom: github.bat --push
goto end

REM --- Status ---
:do_status
git status
goto end

REM --- Checkout: prepnou na vetev, PR, nebo novou vetvu ---
:do_checkout
if "%arg%"=="" goto checkout_missing
if /i "%arg%"=="-b" goto checkout_new_branch
set "prnum=%arg%"
if /i "%prnum:~0,2%"=="pr" set "prnum=%prnum:~2%"
echo %prnum%|findstr /r "^[0-9][0-9]*$" >nul
if not errorlevel 1 goto checkout_pr
goto checkout_branch

:checkout_missing
echo [ERROR] Zadaj nazev vetve, cislo PR, nebo "-b nazev".
echo.
echo Priklady:
echo     github.bat --checkout main
echo     github.bat --checkout 123
echo     github.bat --checkout -b moje-vetev
goto end

:checkout_new_branch
if not "%~3"=="" goto checkout_new_branch_ok
echo [ERROR] Zadaj nazev nove vetvy.
echo     github.bat --checkout -b moje-vetev
goto end
:checkout_new_branch_ok
git checkout -b "%~3"
goto end

:checkout_pr
echo [INFO] Prepinam na PR #%prnum%...
gh pr checkout %prnum%
goto end

:checkout_branch
call :check_commits
if errorlevel 1 goto end
call :check_remote
if errorlevel 1 goto end
echo [INFO] Stahuji remote vetve...
git fetch origin --prune
git checkout "%arg%"
goto end

REM --- Usage Function ---
:usage
echo.
echo ==================================================
echo       GitHub Automation Script (github.bat)
echo ==================================================
echo Pouziti: github.bat [vlajka] [argument]
echo.
echo Zavislosti:
echo   - Git (https://git-scm.com)
echo   - GitHub CLI gh (https://cli.github.com) - k checkout PR
echo     Prihlaseni: gh auth login
echo.
echo Vlajky:
echo   --pull            Stahne nejnovejsi zmeny (fetch + pull aktualni vetve)
echo   --push            Odesle aktualni vetev na GitHub (git push -u origin)
echo   --status          Zobrazi stav Git repozitare (git status)
echo   --checkout X      Prepnou na jina vetv nebo PR
echo   --checkout -b X   Vytvori novou vetev X a prepnou na ni
echo.
echo Priklady:
echo   github.bat --checkout main
echo   github.bat --checkout moje-vetev
echo   github.bat --checkout 123         (PR s cislem 123)
echo   github.bat --checkout pr123       (stejne jako 123)
echo   github.bat --checkout -b moje-vetev
echo.
echo Postup pri odeslani zmen na GitHub:
echo   1. git add [soubory]         - pridej upravene soubory
echo   2. git commit -m "zprava"    - uloz zmeny s popisem
echo   3. github.bat --push         - odesli svou vetev na GitHub
echo   4. Zaloz PR na GitHubu       - main je chraneny, jde se pres PR
echo.
echo Poznamka: main je chraneny - do main se dostanes
echo           pouze pres PR. Vytvor si vetev, pushni ji
echo           a na GitHubu z nej zaloz PR.
echo ==================================================
echo.
pause
exit /b

:end
endlocal
exit /b 0