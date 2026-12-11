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
set "OutPath=%~dpn1_clean%~x1"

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
set "VALID_AUDIO= "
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
    
    set "VALID_AUDIO=!VALID_AUDIO!!IDX! "
    set "SIZE_TEXT="

    if not "!BYTES!"=="" (
        if "!BYTES:~7!"=="" (
            set /a "MB=(!BYTES! + 524288) / 1048576"
        ) else (
            set "B_K=!BYTES:~0,-3!"
            set /a "MB=(!B_K! + 512) / 1024"
        )
        set "SIZE_TEXT=~!MB! МБ"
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
                    set "SIZE_TEXT=~!MB! МБ (!RAW_VAL!)"
                )
            )
        )
    )

    echo   [!IDX!] Язык: !LANG! ^| Кодек: !CODEC! ^| Название: !TITLE! ^| Размер: !SIZE_TEXT!
)

if "!HAS_AUDIO!"=="0" (
    echo В файле "%FileName%" аудиодорожки не найдены.
    pause
    exit /b
)

:: ==========================================
:: 2. СУБТИТРЫ (мгновенный анализ по заголовку MKV)
:: ==========================================
echo.
echo Найденные субтитры:
set "VALID_SUBS= "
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
    
    set "VALID_SUBS=!VALID_SUBS!!IDX! "
    set "SIZE_TEXT="

    if not "!BYTES!"=="" (
        if "!BYTES:~7!"=="" (
            set /a "KB=(!BYTES! + 512) / 1024"
            set /a "MB=(!KB! + 512) / 1024"
            if !KB! EQU 0 (
                set "SIZE_TEXT=!BYTES! Б"
            ) else if !MB! EQU 0 (
                set "SIZE_TEXT=!KB! KiB"
            ) else (
                set "SIZE_TEXT=~!MB! МБ"
            )
        ) else (
            set "B_K=!BYTES:~0,-3!"
            set /a "MB=(!B_K! + 512) / 1024"
            set "SIZE_TEXT=~!MB! МБ"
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
                    if !MB! EQU 0 (
                        set "SIZE_TEXT=!RAW_VAL!"
                    ) else (
                        set "SIZE_TEXT=~!MB! МБ (!RAW_VAL!)"
                    )
                )
            )
        )
    )

    echo   [!IDX!] Язык: !LANG! ^| Формат: !CODEC! ^| Название: !TITLE! ^| Размер: !SIZE_TEXT!
)

if "!HAS_SUBS!"=="0" (
    echo   Субтитры не найдены.
)

:: ==========================================
:: 3. ВЫБОР АУДИОДОРОЖЕК
:: ==========================================
echo.
set /p "AUDIO_STR=Введите номера АУДИО, которые нужно ОСТАВИТЬ (например: 1, 6): "
if "%AUDIO_STR%"=="" (
    echo Ошибка: Не выбрано ни одной аудиодорожки. Операция отменена.
    pause
    exit /b
)

set "SELECTED_AUDIO=%AUDIO_STR:,= %"
set "MAP_ARGS="
set "AUDIO_COUNT=0"

for %%I in (%SELECTED_AUDIO%) do (
    echo !VALID_AUDIO! | findstr /C:" %%I " >nul
    if !ERRORLEVEL! EQU 0 (
        set "MAP_ARGS=!MAP_ARGS! -map 0:%%I"
        set /a AUDIO_COUNT+=1
    ) else (
        echo Предупреждение: Аудиопоток #%%I не найден и будет пропущен.
    )
)

if !AUDIO_COUNT! EQU 0 (
    echo Ошибка: Не выбрано ни одной корректной аудиодорожки. Операция отменена.
    pause
    exit /b
)

:: ==========================================
:: 4. ВЫБОР СУБТИТРОВ
:: ==========================================
set "SUB_ARGS="
if "!HAS_SUBS!"=="1" (
    set /p "SUB_STR=Субтитры: введите номера (например: 8, 9), Enter = оставить ВСЕ, n = удалить ВСЕ: "
    if "!SUB_STR!"=="" (
        set "SUB_ARGS=-map 0:s?"
    ) else if /i "!SUB_STR!"=="n" (
        set "SUB_ARGS="
    ) else if /i "!SUB_STR!"=="н" (
        set "SUB_ARGS="
    ) else if /i "!SUB_STR!"=="нет" (
        set "SUB_ARGS="
    ) else if /i "!SUB_STR!"=="no" (
        set "SUB_ARGS="
    ) else (
        set "SELECTED_SUBS=!SUB_STR:,= !"
        for %%S in (!SELECTED_SUBS!) do (
            echo !VALID_SUBS! | findstr /C:" %%S " >nul
            if !ERRORLEVEL! EQU 0 (
                set "SUB_ARGS=!SUB_ARGS! -map 0:%%S"
            ) else (
                echo Предупреждение: Поток субтитров #%%S не найден и будет пропущен.
            )
        )
    )
)

:: ==========================================
:: 5. БЫСТРАЯ СБОРКА НОВОГО ФАЙЛА И СТАТИСТИКА
:: ==========================================
echo.
echo Сборка нового файла...
ffmpeg -hide_banner -v warning -stats -probesize 32k -analyzeduration 0 -i "%FullPath%" -map 0:v %MAP_ARGS% %SUB_ARGS% -c copy -disposition:a:0 default -y "%OutPath%"

if %ERRORLEVEL% EQU 0 (
    if exist "%OutPath%" (
        for %%F in ("%FullPath%") do set "OLD_BYTES=%%~zF"
        for %%F in ("%OutPath%") do set "NEW_BYTES=%%~zF"
        
        set "OLD_10M=!OLD_BYTES:~0,-7!"
        if "!OLD_10M!"=="" set "OLD_10M=0"
        set /a "OLD_GB10=(!OLD_10M! * 100) / 1074"
        set /a "OLD_INT=OLD_GB10 / 10"
        set /a "OLD_DEC=OLD_GB10 %% 10"

        set "NEW_10M=!NEW_BYTES:~0,-7!"
        if "!NEW_10M!"=="" set "NEW_10M=0"
        set /a "NEW_GB10=(!NEW_10M! * 100) / 1074"
        set /a "NEW_INT=NEW_GB10 / 10"
        set /a "NEW_DEC=NEW_GB10 %% 10"

        set "OLD_M=!OLD_BYTES:~0,-6!"
        if "!OLD_M!"=="" set "OLD_M=0"
        set "NEW_M=!NEW_BYTES:~0,-6!"
        if "!NEW_M!"=="" set "NEW_M=0"
        set /a "SAVED_MB=((!OLD_M! - !NEW_M!) * 1000) / 1049"
        
        echo.
        echo Готово! Файл сохранен: "%OutPath%"
        echo Было: !OLD_INT!,!OLD_DEC! ГБ ^| Стало: !NEW_INT!,!NEW_DEC! ГБ ^| Сэкономлено: !SAVED_MB! МБ
        echo.
        pause
        exit /b
    )
)

echo.
echo Произошла ошибка при сборке файла.
pause
