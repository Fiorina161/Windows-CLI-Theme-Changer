@echo off
rem ==========================================================================
rem theme.cmd - switch Windows, Windows Terminal, and the desktop wallpaper
rem between a light and a dark preset in one command.
rem
rem Usage: theme light
rem        theme dark
rem
rem Optional environment variables. Set any of these in your shell profile to
rem override the defaults baked in below:
rem   TERM_LIGHT_THEME  Windows Terminal color scheme used by light mode
rem   TERM_DARK_THEME   Windows Terminal color scheme used by dark mode
rem   WALLPAPER_LIGHT   full path to the wallpaper used by light mode
rem   WALLPAPER_DARK    full path to the wallpaper used by dark mode
rem ==========================================================================

rem Delayed expansion lets a variable be read inside the same parenthesized
rem block that just assigned it, using the !NAME! syntax rather than %NAME%.
setlocal enabledelayedexpansion

rem --- 1. Choose the settings for the requested mode ----------------------
rem This section applies nothing. Each branch only selects the values that
rem the sections further down write out.
rem
rem Windows keeps the theme as two independent registry flags, which is why
rem the Personalization Colors panel offers Light, Dark, and Custom:
rem   AppsUseLightTheme     1 = light app windows,  0 = dark app windows
rem   SystemUsesLightTheme  1 = light taskbar, Start, and system flyouts
rem                         0 = dark taskbar, Start, and system flyouts
if /i "%~1"=="light" (
    set "MODE=light"
    set "APPS_VALUE=1"
    rem Apps go light while the Windows shell - taskbar, Start, and the
    rem system flyouts - stays dark. That mix is the Custom option in the
    rem Personalization Colors panel.
    rem
    rem TO REVERT to a fully light desktop, change the 0 on the next line
    rem to a 1. Nothing else needs to change.
    set "SYSTEM_VALUE=0"
    rem Fall back to a built-in scheme name only when the environment has
    rem not already picked one.
    if not defined TERM_LIGHT_THEME set "TERM_LIGHT_THEME=Flexoki Light"
    set "TERM_THEME=!TERM_LIGHT_THEME!"
    set "WALLPAPER=%WALLPAPER_LIGHT%"
) else if /i "%~1"=="dark" (
    set "MODE=dark"
    rem Both flags off is the plain Dark option in the Colors panel.
    set "APPS_VALUE=0"
    set "SYSTEM_VALUE=0"
    if not defined TERM_DARK_THEME set "TERM_DARK_THEME=One Half Dark"
    set "TERM_THEME=!TERM_DARK_THEME!"
    set "WALLPAPER=%WALLPAPER_DARK%"
) else (
    rem Any other argument, including no argument at all, is a usage error.
    echo Usage: theme [light^|dark]
    exit /b 1
)

rem --- 2. Write the two theme flags to the registry -----------------------
rem These are the same two values the Colors panel toggles.
reg add "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v AppsUseLightTheme /t REG_DWORD /d %APPS_VALUE% /f
reg add "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v SystemUsesLightTheme /t REG_DWORD /d %SYSTEM_VALUE% /f

rem --- 3. Apply this mode's wallpaper -------------------------------------
rem Skipped when the matching WALLPAPER_ variable is unset or empty. The
rem path is copied into WALLPAPER_ENV so PowerShell can read it as an
rem environment variable, which sidesteps quoting trouble with spaces.
rem SystemParametersInfo action 20 is SPI_SETDESKWALLPAPER; the trailing 3
rem asks it to persist the choice and notify running programs.
if not "%WALLPAPER%"=="" (
    if exist "%WALLPAPER%" (
        set "WALLPAPER_ENV=%WALLPAPER%"
        powershell -NoProfile -Command "Add-Type -Namespace Win32 -Name Wallpaper -MemberDefinition '[DllImport(\"user32.dll\", CharSet = CharSet.Auto)] public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);'; [Win32.Wallpaper]::SystemParametersInfo(20, 0, $env:WALLPAPER_ENV, 3) | Out-Null"
    ) else (
        echo Warning: wallpaper file not found: %WALLPAPER%
    )
)

rem --- 4. Tell already-running programs that the colors changed -----------
rem Broadcasting WM_SETTINGCHANGE with the ImmersiveColorSet payload is
rem what makes open windows repaint themselves in the new theme.
powershell -NoProfile -Command "Add-Type -Namespace Win32 -Name NativeMethods -MemberDefinition '[DllImport(\"user32.dll\", SetLastError = true, CharSet = CharSet.Auto)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);'; $HWND_BROADCAST = [IntPtr]0xffff; $WM_SETTINGCHANGE = 0x1a; $result = [UIntPtr]::Zero; [Win32.NativeMethods]::SendMessageTimeout($HWND_BROADCAST, $WM_SETTINGCHANGE, [UIntPtr]::Zero, 'ImmersiveColorSet', 2, 5000, [ref]$result) | Out-Null"

rem Explorer caches the theme and ignores the broadcast above, so bouncing
rem it is the only reliable way to repaint the taskbar and Start menu.
taskkill /F /IM explorer.exe >nul 2>&1
start explorer.exe

rem --- 5. Point Windows Terminal at the matching color scheme -------------
rem Rewrites every colorScheme value in settings.json, then saves as UTF-8
rem with no byte order mark, because Windows Terminal rejects a BOM.
set "TERM_THEME_ENV=%TERM_THEME%"
powershell -NoProfile -Command "$p = \"$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json\"; if (Test-Path $p) { $c = Get-Content -Raw -Path $p; $c = $c -replace '\"colorScheme\":\s*\"[^^\"]*\"', ('\"colorScheme\": \"' + $env:TERM_THEME_ENV + '\"'); [System.IO.File]::WriteAllText($p, $c, (New-Object System.Text.UTF8Encoding($false))) }"

rem --- 6. Report what was actually applied --------------------------------
rem WALLPAPER_APPLIED records whether section 3 really found the file, so
rem the summary never claims a wallpaper that was missing.
set "WALLPAPER_APPLIED="
if not "%WALLPAPER%"=="" if exist "%WALLPAPER%" set "WALLPAPER_APPLIED=1"

if defined WALLPAPER_APPLIED (
    echo Switched to %MODE% theme ^(%TERM_THEME%^), wallpaper: %WALLPAPER%.
) else (
    echo Switched to %MODE% theme ^(%TERM_THEME%^).
)
