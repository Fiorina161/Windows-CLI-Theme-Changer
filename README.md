# Command line interface theme switcher for Windows.

The `theme.cmd` file contains the logic, whereas `light.cmd` and `dark.cmd` are just shortcut that invoke `theme.cmd`.

Environment variables are uses to chose the wallpaper and Windows Terminal theme for both light and dark modes.

Light mode is dark windows mode and light apps mode, a personnal preference that you can change at will (read comments in `theme.cmd`).

## Variables for the Windows Terminal:

- TERM_LIGHT_THEME
- TERM_DARK_THEME

## Variables for the wallpaper file to use:

- WALLPAPER_LIGHT
- WALLPAPER_DARK
