# Webb Wallpaper

[English](README.md) · [中文使用指南](https://runchengxie.github.io/webb-wallpaper/index.zh-CN.html)

每天自动从 [韦布空间望远镜图库](https://esawebb.org/images/) 挑一张照片做壁纸，让一张图铺满所有屏幕。需要 Windows 11 和 PowerShell 7.4 或更高版本，无需安装 Wally。

## 先看看效果，不换壁纸

[下载压缩包](https://github.com/runchengxie/webb-wallpaper/archive/refs/heads/main.zip)并解压。在 `Webb.ps1` 所在的文件夹里打开 PowerShell，运行下面的命令。

~~~powershell
./Webb.ps1 -Preview
~~~

按 PowerShell 显示的路径打开 JPG 图片。图片会按四屏布局裁成 4680 × 2560。看看照片边缘，确认想保留的部分还在。

## 每天早上自动换壁纸

如果你用过旧版 Wally Span，先[移除旧任务](docs/rotation.md#upgrading-from-wally-span)。

~~~powershell
./Install-Webb.ps1 -Hour 9
~~~

以后每天上午 9 点自动更换。想现在就换，运行 `./Webb.ps1`。脚本会重新选图，可能和预览的照片不同。

## 停止自动更换

~~~powershell
Unregister-ScheduledTask -TaskName WebbWallpaper
~~~

按提示确认后，当前壁纸会保留。

[指定照片、调整时间和排查问题（英文）](docs/rotation.md) · [使用 Wally 显示 Unsplash 照片（英文）](docs/wally.md)
