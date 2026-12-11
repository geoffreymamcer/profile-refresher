#nullable enable
using System;
using System.Collections.Generic;
using System.Linq;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

namespace ProfileRefresher;

/// <summary>
/// Tells whether a game (or any full-screen app) is in front, so the app doesn't bring a browser window
/// forward then: that takes the mouse away from the game (it loses its mouse lock).
/// A game counts when it covers the whole screen, or when its program name is in the list
/// (for games played in a window, e.g. "GenshinImpact").
/// </summary>
public static class GameGuard
{
    /// <summary>What's in front, if it counts as a game; null otherwise.</summary>
    public static string? GameInFront(IReadOnlyCollection<string> extraApps)
    {
        IntPtr hwnd = GetForegroundWindow();
        if (hwnd == IntPtr.Zero) return null;

        GetWindowThreadProcessId(hwnd, out uint pid);
        if (pid == 0 || pid == Environment.ProcessId) return null;

        string cls = ClassName(hwnd);
        if (cls is "Progman" or "WorkerW" or "Shell_TrayWnd" or "Shell_SecondaryTrayWnd") return null; // desktop, taskbar

        string name = "";
        try
        {
            using var p = Process.GetProcessById((int)pid);
            name = p.ProcessName;
        }
        catch { /* exited */ }

        if (name.Length > 0 && extraApps.Any(a => string.Equals(a, name, StringComparison.OrdinalIgnoreCase)))
            return name;
        if (name is "chrome" or "msedge" or "explorer") return null; // a full-screen browser or Explorer isn't a game

        // Exclusive full screen (DirectX), as Windows itself reports it.
        if (SHQueryUserNotificationState(out int state) == 0 && state == QUNS_RUNNING_D3D_FULL_SCREEN)
            return name.Length > 0 ? name : "a full-screen app";

        // Borderless full screen: the window covers its whole monitor (a maximized window stops at the taskbar).
        if (!GetWindowRect(hwnd, out var r)) return null;
        var mon = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
        var mi = new MONITORINFO { cbSize = Marshal.SizeOf<MONITORINFO>() };
        if (mon == IntPtr.Zero || !GetMonitorInfo(mon, ref mi)) return null;
        bool covers = r.Left <= mi.rcMonitor.Left && r.Top <= mi.rcMonitor.Top &&
                      r.Right >= mi.rcMonitor.Right && r.Bottom >= mi.rcMonitor.Bottom;
        return covers ? (name.Length > 0 ? name : "a full-screen app") : null;
    }

    /// <summary>"GenshinImpact, YuanShen.exe" → program names without ".exe".</summary>
    public static List<string> ParseList(string text) => text
        .Split(new[] { ',', ';', '\n' }, StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
        .Select(s => s.EndsWith(".exe", StringComparison.OrdinalIgnoreCase) ? s[..^4] : s)
        .Where(s => s.Length > 0)
        .ToList();

    private static string ClassName(IntPtr hwnd)
    {
        var sb = new StringBuilder(256);
        return GetClassName(hwnd, sb, sb.Capacity) > 0 ? sb.ToString() : "";
    }

    private const int QUNS_RUNNING_D3D_FULL_SCREEN = 3;
    private const uint MONITOR_DEFAULTTONEAREST = 2;

    [StructLayout(LayoutKind.Sequential)]
    private struct RECT { public int Left, Top, Right, Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    private struct MONITORINFO { public int cbSize; public RECT rcMonitor; public RECT rcWork; public uint dwFlags; }

    [DllImport("user32.dll")] private static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
    [DllImport("user32.dll")] private static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] private static extern IntPtr MonitorFromWindow(IntPtr hWnd, uint flags);
    [DllImport("user32.dll")] private static extern bool GetMonitorInfo(IntPtr hMonitor, ref MONITORINFO info);
    [DllImport("shell32.dll")] private static extern int SHQueryUserNotificationState(out int state);
}
