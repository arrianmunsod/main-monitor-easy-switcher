# Main Monitor Easy Switcher

A small PowerShell tray app that easily switches your Windows main (primary) monitor with a hotkey. 

## Features

- Switch the main monitor with one key or a key combination
- Simple settings window to choose your hotkey
- Optional auto-start when you sign in to Windows
- Runs quietly in the system tray
- No installation and no third-party tools

## Requirements

- Windows 10
- Windows PowerShell 5.1 (included with Windows 10)
- Two or more monitors, set to **Extend**

## Getting started

1. Download `MonitorToggle.ps1` and put it in a permanent folder, such as `C:\Tools`.
2. Right-click the file and choose **Run with PowerShell**.
3. Click **Change hotkey** and press the key or combination you want.
4. Optional: tick **Start when Windows boots**.

The default hotkey is **Ctrl+Alt+M**.

## Usage

| Action | How |
| --- | --- |
| Switch monitor | Press your hotkey, or click **Switch now** |
| Open settings | Double-click the tray icon |
| Quit | Right-click the tray icon and choose **Exit** |

Closing the settings window keeps the app running in the tray.

With three or more monitors, each press makes one of the non-primary monitors the main one, so it may not cycle through all of them.

## Notes

- A single-key hotkey is captured system-wide while the app runs, so pick a key you don't otherwise use, such as Pause or Scroll Lock.
- F12 is reserved by Windows. Keys already registered by another app are rejected.
- Switch monitors before launching a game, as many games only pick a screen at startup.
- If you move the script, untick and re-tick **Start when Windows boots**.

## Troubleshooting

If Windows blocks the script, open PowerShell in its folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\MonitorToggle.ps1
```

Only run scripts you have read and trust.

## Uninstall

1. Untick **Start when Windows boots**.
2. Exit from the tray icon.
3. Delete `MonitorToggle.ps1` and `%APPDATA%\MonitorToggle.json`.

## Development Note

AI-assisted development. The code was reviewed and tested by the author.

---

<p align="center">
  <a href="https://github.com/arrianmunsod">
    <strong>← BACK TO ARRIAN'S GITHUB PROFILE</strong>
  </a>
  <br>
  <sub>Explore more projects, scripts, and technical documentation.</sub>
</p>
