# Wally session watcher

[Back to Webb Wallpaper](../README.md)

Run WallySpan.exe to keep Wally – Unsplash Wallpapers in Span mode on Windows 11 x64. The program runs in your current session without a window, network calls, scheduled tasks or login registration. Use the same executable with --stop to exit.

It checks two seconds after startup and after writes to the current user's Desktop registry key settle. It reads the active images from IDesktopWallpaper. If every connected display uses an existing file in the Wally Store package's LocalState/Unsplash folder, it enforces Span, choosing the primary display's image if the images differ. A manual layout change on Wally images will also be reverted. Mixed sources are skipped. It does not filter, download or resize photos.

The package folder is specific to the tested Store edition. Changes that do not write the watched registry key may be missed. A failed check waits for another notification. Paths of MAX_PATH or more are unsupported.

## Build and verify

Use Zig 0.13.0 on Windows x64 in PowerShell. Run these commands from the repository root with the previous instance stopped.

~~~powershell
$exe = Join-Path $env:TEMP WallySpan.exe
zig cc -Os -Wall -Wextra -Werror -municode '-Wl,--subsystem,windows' -s main.c -lole32 -lshell32 -ladvapi32 -luser32 -o $exe
foreach ($arg in '--self-test','--check') {
    (Start-Process $exe -ArgumentList $arg -Wait -PassThru).ExitCode
}
Start-Process $exe
# To end the session early
# Start-Process $exe -ArgumentList '--stop' -Wait
~~~

The self-test returns 0 on success. The read-only check returns 0 for a shared Wally image in Span, 2 for skipped sources, 3 if the layout needs correction, and 4 if the images differ. Other codes include 1 for failure, 5 for a duplicate watcher and 6 for unknown arguments.

For a live smoke test, start with a shared Wally image in Span. While the watcher runs, select Fill, wait five seconds and run --check. Expect 0 and the same image on all displays. Stop the watcher before selecting another layout permanently.
