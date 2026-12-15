# Webb wallpaper rotation

[Back to the quick start](../README.md)

## Upgrading from Wally Span

If you installed the old Webb rotation, remove its schedule before running the new installer. Otherwise both tasks can change the desktop.

~~~powershell
Unregister-ScheduledTask -TaskName WallySpan-Webb
~~~

The new task uses a separate cache. Keep the old files while Windows still displays an image from that directory.

## Choose a photo

Run these commands in PowerShell 7.4 or later from the project folder. Preview prints the title, the ESA page with photo credits and the local JPG path. To apply that same photo, take its ID from the ESA link and replace `weic2425a` below. The ID must be in your local catalog.

~~~powershell
./Webb.ps1 -Preview
./Webb.ps1 -Id weic2425a
~~~

Use `./Webb.ps1 -Refresh -Preview` to request a new catalog without changing your desktop. Preview files can stay in the cache.

## Change the time or update the script

Run `./Install-Webb.ps1 -Hour 18` for 6 PM. Use an hour from 0 to 23 in local time. Run the installer again with your preferred hour after updating the source files.

The installer copies `Webb.ps1` and `Desktop.cs` to `%LOCALAPPDATA%\WebbWallpaper\bin`. The Windows task `WebbWallpaper` runs as the signed-in user, catches up after a missed start and exits after setting the wallpaper to Span. To run the installed copy now, use this command.

~~~powershell
& "$env:LOCALAPPDATA\WebbWallpaper\bin\Webb.ps1"
~~~

Removing the task leaves the installed files, cache and current wallpaper intact.

## How photos are selected

On first use and every seven calendar days, the script checks the first two [ESA/Webb gallery](https://esawebb.org/images/) pages and the latest releases. It skips likely charts and illustrations by title. Some labeled photos can still get through.

Images must be at least 4680 × 2560, at most 125 megapixels and between 1.28 and 2.95 times as wide as they are tall. The script tries a large JPEG first, then the original TIFF. It scales the photo and crops the center to 4680 × 2560 regardless of your display layout.

## Troubleshooting

- **The photo changed again.** Disable other wallpaper timers and check for the old Wally Span task.
- **A photo repeated.** The script normally skips the last ten IDs. A small catalog or a failed download can bring a photo back sooner.
- **No new photo appeared.** Run the installed copy above to see warnings. A failed refresh reuses the previous catalog. If no usable image is available, the desktop stays unchanged. Gallery markup and download paths can change. When a request fails without an HTTP response, the script retries once without the proxy.
- **Check the script offline.** Run `./Test-Webb.ps1` from the project folder. Expect `Webb tests passed`. The test uses temporary files and leaves the desktop alone.

The cache at `%LOCALAPPDATA%\WebbWallpaper\Webb` holds `catalog.json`, `recent.json` and the cropped photos. Keep unrelated files elsewhere. As photos drop out of the ten most recent selections, the script removes their cached copies.
