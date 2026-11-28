using System;
using System.IO;

namespace GungeonOnline
{
    /// <summary>
    /// Small platform helpers. The mod's game-facing code is platform-neutral; this is the one place that
    /// asks which OS it is running under. It is used by Reports (open a folder), UpdateCheck (no Windows
    /// updater on other OSes) and FreezeProbe (dev-only Windows P/Invokes).
    /// </summary>
    internal static class Platform
    {
        public static bool IsWindows
        {
            get { return Environment.OSVersion.Platform == PlatformID.Win32NT; }
        }

        /// <summary>
        /// Mono on macOS reports PlatformID.MacOSX. A few older runtimes report Unix there instead, so
        /// also check for the macOS-only folder as a fallback.
        /// </summary>
        public static bool IsMacOS
        {
            get
            {
                if (Environment.OSVersion.Platform == PlatformID.MacOSX) return true;
                return Environment.OSVersion.Platform == PlatformID.Unix && Directory.Exists("/System/Library/CoreServices");
            }
        }

        public static bool IsLinux
        {
            get { return !IsWindows && !IsMacOS; }
        }

        /// <summary>
        /// Open a folder (or a URL) in the OS's own file manager / browser: Explorer on Windows, open on
        /// macOS, xdg-open on Linux. Failures are silent — opening a window must never break the game.
        /// </summary>
        public static void RevealInFileManager(string path)
        {
            try
            {
                string app;
                string arg;
                if (IsWindows) { app = "explorer.exe"; arg = "\"" + path + "\""; }
                else if (IsMacOS) { app = "open"; arg = path; }
                else { app = "xdg-open"; arg = path; }
                System.Diagnostics.Process.Start(app, arg);
            }
            catch (Exception) { }
        }
    }
}
