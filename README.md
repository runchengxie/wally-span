# Webb Wallpaper

[中文](README.zh-CN.md) · [Setup guide](https://runchengxie.github.io/webb-wallpaper/)

Get a new [James Webb Space Telescope photo](https://esawebb.org/images/) on your desktop each day. One picture stretches across all your screens. You need Windows 11 and PowerShell 7.4 or later. You don't need Wally.

## Try it without changing your wallpaper

[Download the ZIP](https://github.com/runchengxie/webb-wallpaper/archive/refs/heads/main.zip), unzip it and open PowerShell in the folder containing `Webb.ps1`.

~~~powershell
./Webb.ps1 -Preview
~~~

Open the JPG at the path PowerShell prints. The script crops each photo to 4680 × 2560 for a four-screen setup. Check the edges before you decide to use it.

## Change it every morning

[Upgrading from Wally Span?](docs/rotation.md#upgrading-from-wally-span) Remove the old task first.

~~~powershell
./Install-Webb.ps1 -Hour 9
~~~

This schedules a daily change at 9 AM local time. To change your wallpaper right away, run `./Webb.ps1`. It may pick a different photo from the preview.

## Stop daily changes

~~~powershell
Unregister-ScheduledTask -TaskName WebbWallpaper
~~~

Confirm when prompted. Your current wallpaper stays in place.

[Choose a photo, change the time or troubleshoot](docs/rotation.md) · [Wally for Unsplash](docs/wally.md)
