# Webb Wallpaper

[Setup guide](https://runchengxie.github.io/webb-wallpaper/) · [中文指南](https://runchengxie.github.io/webb-wallpaper/index.zh-CN.html)

Rotate ESA/Webb images across Windows displays each day. The scheduled script runs independently of Wally. An optional Wally session watcher is included for Unsplash users.

## ESA Webb rotation

Windows 11 and PowerShell 7.4+ are required. If upgrading from Wally Span, unregister the old task with `Unregister-ScheduledTask -TaskName WallySpan-Webb` before installing. The new task uses a separate cache. Keep the old files while Windows still displays an image from that directory. Run from a stable checkout in PowerShell 7 as the desktop user.

~~~powershell
./Test-Webb.ps1
./Webb.ps1 -Preview
./Install-Webb.ps1 -Hour 9
& "$env:LOCALAPPDATA\WebbWallpaper\bin\Webb.ps1"
~~~

The installer copies the script and COM helper to LocalAppData and registers WebbWallpaper for the current interactive user. The task runs once daily at the chosen local hour, with missed starts enabled. It exits after setting Span. Run the installer again after updating the checkout. To stop rotation, run the following command. It leaves the current background and cache intact.

~~~powershell
Unregister-ScheduledTask -TaskName WebbWallpaper -Confirm:$false
~~~

The [ESA/Webb gallery](https://esawebb.org/images/) is checked on the first run and every seven calendar days. The script samples the first two gallery pages and the latest releases. It filters by title and dimensions. Some annotated images can pass the filter. It accepts images at least 4680 by 2560 pixels with aspect ratios from 1.28 to 2.95 and at most 125 megapixels. Full-size JPEGs are preferred with original TIFF fallback. The desktop copy is center-cropped to 4680 by 2560 for a four-display layout. This can crop subjects near the edges.

The dedicated cache under %LOCALAPPDATA%\WebbWallpaper\Webb stores the catalog, recent IDs and rendered images. Keep unrelated files out of this directory. The last ten images are excluded from normal selection and older rotation copies are removed. A cached alternative may repeat sooner when downloads fail. If no alternative is available the task fails without selecting another image. A failed gallery refresh reuses the previous catalog. Transport errors trigger a direct retry without the proxy.

Use -Preview to populate the cache without changing the desktop, -Refresh to request a catalog update or -Id weic2425a to select an available catalog ID. Manual previews may leave additional cache files. See the ESA image page linked in the output for credits. The gallery markup and download paths can change.

## Wally session watcher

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
