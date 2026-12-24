param([switch]$Hidden)

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class HotkeyForm : Form {
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr h, int id, uint mod, uint vk);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr h, int id);
    [DllImport("kernel32.dll")] static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);

    public bool Capturing;
    public event Action<Keys> Captured;
    public event Action Pressed;

    public static void HideConsole() { ShowWindow(GetConsoleWindow(), 0); }
    public void Unbind() { UnregisterHotKey(Handle, 1); }
    public bool Bind(Keys k) {
        Unbind();
        uint mod = 0x4000;   // no auto-repeat
        if ((k & Keys.Alt) != 0) mod |= 1;
        if ((k & Keys.Control) != 0) mod |= 2;
        if ((k & Keys.Shift) != 0) mod |= 4;
        return RegisterHotKey(Handle, 1, mod, (uint)(k & Keys.KeyCode));
    }
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x312 && Pressed != null) Pressed();
        base.WndProc(ref m);
    }
    protected override bool ProcessCmdKey(ref Message m, Keys k) {
        if (!Capturing) return base.ProcessCmdKey(ref m, k);
        Keys c = k & Keys.KeyCode;
        if (c != Keys.ControlKey && c != Keys.ShiftKey && c != Keys.Menu &&
            c != Keys.LWin && c != Keys.RWin) Captured(k);
        return true;
    }
}

public static class Monitors {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct DISPLAY_DEVICE {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Name;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Text;
        public int Flags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Id;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Key;
    }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName;
        public short SpecVersion, DriverVersion, Size, DriverExtra;
        public int Fields, X, Y, Orientation, FixedOutput;
        public short Color, Duplex, YResolution, TTOption, Collate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string FormName;
        public short LogPixels;
        public int Bpp, Width, Height, DisplayFlags, Frequency, ICMMethod, ICMIntent,
                   MediaType, DitherType, Reserved1, Reserved2, PanningWidth, PanningHeight;
    }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplayDevices(string dev, int i, ref DISPLAY_DEVICE dd, int flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int ChangeDisplaySettingsEx(string dev, ref DEVMODE dm, IntPtr hwnd, int flags, IntPtr p);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int ChangeDisplaySettingsEx(string dev, IntPtr dm, IntPtr hwnd, int flags, IntPtr p);

    public static void Switch() {
        var names = new List<string>();
        var modes = new List<DEVMODE>();
        int next = -1;
        var dd = new DISPLAY_DEVICE();
        dd.cb = Marshal.SizeOf(dd);
        for (int i = 0; EnumDisplayDevices(null, i, ref dd, 0); i++) {
            if ((dd.Flags & 1) == 0) continue;
            var dm = new DEVMODE();
            dm.Size = (short)Marshal.SizeOf(dm);
            EnumDisplaySettings(dd.Name, -1, ref dm);
            if ((dd.Flags & 4) == 0 && next < 0) next = names.Count;
            names.Add(dd.Name);
            modes.Add(dm);
        }
        if (next < 0) return;
        int dx = modes[next].X, dy = modes[next].Y;
        for (int n = 0; n < names.Count; n++) {
            int i = (next + n) % names.Count;
            var dm = modes[i];
            dm.X -= dx;
            dm.Y -= dy;
            dm.Fields = 0x20;
            int flags = 0x10000001;
            if (i == next) flags |= 0x10;
            ChangeDisplaySettingsEx(names[i], ref dm, IntPtr.Zero, flags, IntPtr.Zero);
        }
        ChangeDisplaySettingsEx(null, IntPtr.Zero, IntPtr.Zero, 0, IntPtr.Zero);
    }
}
"@

[HotkeyForm]::HideConsole()

# Only one copy at a time
$isNew = $false
$mutex = New-Object System.Threading.Mutex($true, "MonitorToggle", [ref]$isNew)
if (-not $isNew) {
    [void][System.Windows.Forms.MessageBox]::Show("Monitor Toggle is already running. Look for its icon near the clock.")
    return
}

$configPath = "$env:APPDATA\MonitorToggle.json"
$linkPath = Join-Path ([Environment]::GetFolderPath("Startup")) "MonitorToggle.lnk"
$state = @{ Key = [System.Windows.Forms.Keys]"Control, Alt, M" }
if (Test-Path $configPath) {
    $state.Key = [System.Windows.Forms.Keys][int](Get-Content $configPath -Raw | ConvertFrom-Json).Key
}

$form = New-Object HotkeyForm
$form.Text = "Monitor Toggle"
$form.ClientSize = "320,170"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.StartPosition = "CenterScreen"

function Add-Control($type, $text, $x, $y, $w) {
    $c = New-Object "System.Windows.Forms.$type"
    $c.Text = $text
    $c.SetBounds($x, $y, $w, 28)
    $form.Controls.Add($c)
    $c
}
$label  = Add-Control Label "" 15 18 290
$change = Add-Control Button "Change hotkey" 15 52 140
$test   = Add-Control Button "Switch now" 165 52 140
$auto   = Add-Control CheckBox "Start when Windows boots" 15 92 290
$status = Add-Control Label "" 15 128 290
$auto.Checked = Test-Path $linkPath

function Show-Key($k) { (New-Object System.Windows.Forms.KeysConverter).ConvertToString($k) }
function Set-Hotkey($k) {
    if ($form.Bind($k)) {
        $state.Key = $k
        @{ Key = [int]$k } | ConvertTo-Json | Set-Content $configPath
        $status.Text = "Hotkey is active."
    } else {
        [void]$form.Bind($state.Key)
        $status.Text = "$(Show-Key $k) is taken or reserved. Try another."
    }
    $label.Text = "Current hotkey: $(Show-Key $state.Key)"
}

$change.add_Click({
    $form.Unbind()
    $form.ActiveControl = $null
    $form.Capturing = $true
    $status.Text = "Press a key or combo (Esc to cancel)..."
})
$form.add_Captured({
    param($k)
    $form.Capturing = $false
    if ($k -eq [System.Windows.Forms.Keys]::Escape) { $k = $state.Key }
    Set-Hotkey $k
})
$form.add_Pressed({ [Monitors]::Switch() })
$test.add_Click({ [Monitors]::Switch() })

$auto.add_CheckedChanged({
    if ($auto.Checked) {
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut($linkPath)
        $link.TargetPath = "powershell.exe"
        $link.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Hidden"
        $link.WindowStyle = 7
        $link.Save()
    } else {
        Remove-Item $linkPath -ErrorAction SilentlyContinue
    }
})

# Tray icon: closing the window keeps the app running
$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = [System.Drawing.SystemIcons]::Application
$tray.Text = "Monitor Toggle"
$tray.Visible = $true
$menu = New-Object System.Windows.Forms.ContextMenu
$open = { $form.Show(); $form.WindowState = "Normal"; $form.Activate() }
[void]$menu.MenuItems.Add("Settings", $open)
[void]$menu.MenuItems.Add("Exit", { $tray.Visible = $false; $form.Unbind(); [System.Windows.Forms.Application]::Exit() })
$tray.ContextMenu = $menu
$tray.add_DoubleClick($open)

$form.add_FormClosing({
    param($s, $e)
    if ($e.CloseReason -eq "UserClosing") {
        $e.Cancel = $true
        if ($form.Capturing) { $form.Capturing = $false; Set-Hotkey $state.Key }
        $form.Hide()
    }
})

$null = $form.Handle
Set-Hotkey $state.Key
if (-not $Hidden) { $form.Show() }
[System.Windows.Forms.Application]::Run()
