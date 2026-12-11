@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

if "%~1"=="" (
    echo Перетащите MKV-файл на этот .bat скрипт или передайте путь параметром.
    pause
    exit /b
)

set "FullPath=%~f1"
set "FileName=%~nx1"

if not exist "%FullPath%" (
    echo Ошибка: Файл "%FullPath%" не найден.
    pause
    exit /b
)

echo.
echo Анализ файла: %FileName%...

:: ==========================================
:: 1. АУДИОДОРОЖКИ (мгновенный анализ по заголовку MKV)
:: ==========================================
echo.
echo Найденные аудиодорожки:
set "HAS_AUDIO=0"

for /f "tokens=*" %%L in ('ffprobe -v error -select_streams a -show_entries stream^=index^,codec_name:stream_tags^=language^,title^,NUMBER_OF_BYTES -of compact^=p^=0:nk^=0 "%FullPath%"') do (
    set "HAS_AUDIO=1"
    set "IDX="
    set "CODEC="
    set "LANG=нет"
    set "TITLE=нет"
    set "BYTES="

    set "ROW=%%L"
    for %%P in ("!ROW:|=" "!") do (
        set "PAIR=%%~P"
        if "!PAIR:~0,6!"=="index=" set "IDX=!PAIR:~6!"
        if "!PAIR:~0,11!"=="codec_name=" set "CODEC=!PAIR:~11!"
        if "!PAIR:~0,13!"=="tag:language=" set "LANG=!PAIR:~13!"
        if "!PAIR:~0,10!"=="tag:title=" set "TITLE=!PAIR:~10!"
        if "!PAIR:~0,20!"=="tag:NUMBER_OF_BYTES=" set "BYTES=!PAIR:~20!"
    )

    if "!LANG!"=="" set "LANG=нет"
    if "!TITLE!"=="" set "TITLE=нет"
    
    set "SIZE_TEXT="

    if not "!BYTES!"=="" (
        if "!BYTES:~7!"=="" (
            set /a "KB=(!BYTES! + 512) / 1024"
            set /a "MB=(!BYTES! + 524288) / 1048576"
        ) else (
            set "B_K=!BYTES:~0,-3!"
            set /a "KB=(!B_K! * 1000) / 1024"
            set /a "MB=(!B_K! + 512) / 1024"
        )
        set "SIZE_TEXT=~!MB! МБ ^| !KB! KiB"
    )

    if "!SIZE_TEXT!"=="" (
        set "SIZE_TEXT=не удалось определить"
        for /f "tokens=*" %%F in ('ffmpeg -hide_banner -nostats -v info -probesize 32k -analyzeduration 0 -i "%FullPath%" -map 0:!IDX! -c copy -f null - 2^>^&1 ^| findstr /C:"video:0"') do (
            set "LINE=%%F"
            for %%W in (!LINE!) do (
                set "WORD=%%W"
                if "!WORD:~0,6!"=="audio:" (
                    set "RAW_VAL=!WORD:audio:=!"
                    set "NUM_KB=!RAW_VAL:KiB=!"
                    set "NUM_KB=!NUM_KB:kB=!"
                    set /a "MB=(!NUM_KB! + 512) / 1024"
                    set "SIZE_TEXT=~!MB! МБ ^| !NUM_KB! KiB"
                )
            )
        )
    )

    echo   [!IDX!] Язык: !LANG! ^| Кодек: !CODEC! ^| Название: !TITLE! ^| Размер: !SIZE_TEXT!
)

if "!HAS_AUDIO!"=="0" (
    echo   Аудиодорожки не найдены.
)

:: ==========================================
:: 2. СУБТИТРЫ (мгновенный анализ по заголовку MKV)
:: ==========================================
echo.
echo Найденные субтитры:
set "HAS_SUBS=0"

for /f "tokens=*" %%L in ('ffprobe -v error -select_streams s -show_entries stream^=index^,codec_name:stream_tags^=language^,title^,NUMBER_OF_BYTES -of compact^=p^=0:nk^=0 "%FullPath%"') do (
    set "HAS_SUBS=1"
    set "IDX="
    set "CODEC="
    set "LANG=нет"
    set "TITLE=нет"
    set "BYTES="

    set "ROW=%%L"
    for %%P in ("!ROW:|=" "!") do (
        set "PAIR=%%~P"
        if "!PAIR:~0,6!"=="index=" set "IDX=!PAIR:~6!"
        if "!PAIR:~0,11!"=="codec_name=" set "CODEC=!PAIR:~11!"
        if "!PAIR:~0,13!"=="tag:language=" set "LANG=!PAIR:~13!"
        if "!PAIR:~0,10!"=="tag:title=" set "TITLE=!PAIR:~10!"
        if "!PAIR:~0,20!"=="tag:NUMBER_OF_BYTES=" set "BYTES=!PAIR:~20!"
    )

    if "!LANG!"=="" set "LANG=нет"
    if "!TITLE!"=="" set "TITLE=нет"
    
    set "SIZE_TEXT="

    if not "!BYTES!"=="" (
        if "!BYTES:~7!"=="" (
            set /a "KB=(!BYTES! + 512) / 1024"
            set /a "MB=(!KB! + 512) / 1024"
            if !KB! EQU 0 (
                set "SIZE_TEXT=!BYTES! Б ^| 0 KiB"
            ) else if !MB! EQU 0 (
                set "SIZE_TEXT=0 МБ ^| !KB! KiB"
            ) else (
                set "SIZE_TEXT=~!MB! МБ ^| !KB! KiB"
            )
        ) else (
            set "B_K=!BYTES:~0,-3!"
            set /a "KB=(!B_K! * 1000) / 1024"
            set /a "MB=(!B_K! + 512) / 1024"
            set "SIZE_TEXT=~!MB! МБ ^| !KB! KiB"
        )
    )

    if "!SIZE_TEXT!"=="" (
        set "SIZE_TEXT=не удалось определить"
        for /f "tokens=*" %%F in ('ffmpeg -hide_banner -nostats -v info -probesize 32k -analyzeduration 0 -i "%FullPath%" -map 0:!IDX! -c copy -f null - 2^>^&1 ^| findstr /C:"video:0"') do (
            set "LINE=%%F"
            for %%W in (!LINE!) do (
                set "WORD=%%W"
                if "!WORD:~0,9!"=="subtitle:" (
                    set "RAW_VAL=!WORD:subtitle:=!"
                    set "NUM_KB=!RAW_VAL:KiB=!"
                    set "NUM_KB=!NUM_KB:kB=!"
                    set /a "MB=(!NUM_KB! + 512) / 1024"
                    set "SIZE_TEXT=~!MB! МБ ^| !NUM_KB! KiB"
                )
            )
        )
    )

    echo   [!IDX!] Язык: !LANG! ^| Формат: !CODEC! ^| Название: !TITLE! ^| Размер: !SIZE_TEXT!
)

if "!HAS_SUBS!"=="0" (
    echo   Субтитры не найдены.
)

echo.
pause
