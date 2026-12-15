#requires -Version 7.4
[CmdletBinding()]
param(
    [string]$Root = "$env:LOCALAPPDATA\WebbWallpaper\Webb",
    [switch]$Preview,
    [switch]$Refresh,
    [ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Id
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName PresentationCore

function Read-Gallery([string]$Html) {
    $pattern = "id: '([\w-]+)',\s+title: '(.*?)',\s+width: (\d+),\s+height: (\d+)"
    foreach ($m in [regex]::Matches($Html, $pattern)) {
        $key = $m.Groups[1].Value
        $title = [Net.WebUtility]::HtmlDecode($m.Groups[2].Value)
        $w = [int]$m.Groups[3].Value
        $h = [int]$m.Groups[4].Value
        if ($w -lt 4680 -or $h -lt 2560 -or $w*$h -gt 125000000) { continue }
        if ($w/$h -lt 1.28 -or $w/$h -gt 2.95) { continue }
        if ($title -match 'collage|location of|cutout|annotat|label|compass|spectr|diagram|infographic|artist|illustrat|concept|chart|graph\b|comparison|side.by.side|montage|mosaic of|inset|scale bar|images\)|map\b|simulation|instrument|engineering|plot\b|overlay|outlin|zoom.in|filters\)') { continue }
        [pscustomobject]@{id=$key; title=$title; width=$w; height=$h}
    }
}

function Save-Json($Path, $Value) {
    ConvertTo-Json -InputObject $Value | Set-Content "$Path.tmp" -Encoding utf8
    [IO.File]::Move("$Path.tmp", $Path, $true)
}

function Request-Webb($Url, $File) {
    $options = @{Uri=$Url; TimeoutSec=75; MaximumRetryCount=0}
    if ($File) { $options.OutFile = $File }
    try { Invoke-WebRequest @options }
    catch {
        if ($_.Exception.Response) { throw }
        Start-Sleep 2
        Invoke-WebRequest @options -NoProxy
    }
}

function Update-Gallery($Path) {
    $existing = @()
    if (Test-Path $Path) {
        $existing = @(Get-Content -Raw $Path | ConvertFrom-Json)
        if (!$Refresh -and (Get-Item $Path).LastWriteTime.Date -gt (Get-Date).Date.AddDays(-7)) {
            return $existing
        }
    }
    try {
        $new = @(foreach ($page in 'page/1/', 'page/2/', '?sort=-release_date') {
            $html = (Request-Webb "https://esawebb.org/images/$page").Content
            Read-Gallery $html
        })
        if (!$new.Count) { throw 'No suitable ESA images found' }
        $items = @($new | Sort-Object id -Unique)
        Save-Json $Path $items
        return $items
    } catch {
        if (!$existing.Count) { throw }
        Write-Warning $_
        return $existing
    }
}

function Convert-Wallpaper($Source, $Target, $Item) {
    $inputStream = [IO.File]::OpenRead($Source)
    try {
        $decoder = [Windows.Media.Imaging.BitmapDecoder]::Create($inputStream, 2, 2)
        $image = $decoder.Frames[0]
        $w = $image.PixelWidth
        $h = $image.PixelHeight
        if ($w -ne $Item.width -or $h -ne $Item.height -or $w -lt 4680 -or $h -lt 2560) {
            throw "Unexpected image size $w x $h"
        }
        $scale = [Math]::Max(4680/$w, 2560/$h)
        $scaled = [Windows.Media.Imaging.TransformedBitmap]::new($image, [Windows.Media.ScaleTransform]::new($scale,$scale))
        $rect = [Windows.Int32Rect]::new([Math]::Floor(($scaled.PixelWidth-4680)/2), [Math]::Floor(($scaled.PixelHeight-2560)/2), 4680, 2560)
        $crop = [Windows.Media.Imaging.CroppedBitmap]::new($scaled, $rect)
        $encoder = [Windows.Media.Imaging.JpegBitmapEncoder]::new()
        $encoder.QualityLevel = 97
        $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($crop))
        $outStream = [IO.File]::Create("$Target.tmp")
        try { $encoder.Save($outStream) } finally { $outStream.Dispose() }
        [IO.File]::Move("$Target.tmp", $Target, $true)
    } finally { $inputStream.Dispose() }
}

function Get-Photo($Item) {
    $key = $Item.id
    if ($key -notmatch '^[a-zA-Z0-9_-]+$') { throw 'Invalid image ID' }
    $target = Join-Path $Root "$key.jpg"
    if (Test-Path -LiteralPath $target) { return $target }
    $temp = Join-Path $Root 'source.part'
    foreach ($url in "https://cdn.esawebb.org/archives/images/large/$key.jpg",
                      "https://esawebb.org/media/archives/images/original/$key.tif") {
        try {
            Request-Webb $url $temp
            Convert-Wallpaper $temp $target $Item
            return $target
        } catch { Write-Warning "$url $_" }
        finally { [IO.File]::Delete($temp) }
    }
    throw "No full resolution image for $key"
}

function Set-WebbDesktop($File) {
    Add-Type -Path "$PSScriptRoot\Desktop.cs"
    [WebbDesktop]::Apply($File)
}

function Invoke-Rotation {
    [IO.Directory]::CreateDirectory($Root) | Out-Null
    $lock = [IO.File]::Open((Join-Path $Root 'rotation.lock'), 'OpenOrCreate','Write','None')
    try {
        $catalog = @(Update-Gallery (Join-Path $Root 'catalog.json'))
        $log = Join-Path $Root 'recent.json'
        $recent = @()
        if (Test-Path $log) { $recent = @(Get-Content -Raw $log | ConvertFrom-Json) }
        $pool = @($catalog | Where-Object { $_.id -notin $recent })
        if (!$pool.Count -and $recent.Count) { $pool = @($catalog | Where-Object { $_.id -ne $recent[0] }) }
        $choices = @($pool | Get-Random -Count 3)
        if ($Id) { $choices = @($catalog | Where-Object id -eq $Id) }
        else {
            $cached = @($catalog | Where-Object {
                $_.id -ne $recent[0] -and $_.id -match '^[a-zA-Z0-9_-]+$' -and
                (Test-Path -LiteralPath (Join-Path $Root "$($_.id).jpg"))
            })
            $choices += @($cached | Get-Random -Count 1)
        }
        foreach ($item in $choices) {
            try { $path = Get-Photo $item } catch { Write-Warning $_; continue }
            Write-Output "$($item.title) | https://esawebb.org/images/$($item.id)/ | $path"
            if ($Preview) { return }
            Set-WebbDesktop $path
            $all = @($item.id) + @($recent | Where-Object { $_ -ne $item.id })
            Save-Json $log @($all | Select-Object -First 10)
            foreach ($old in ($all | Select-Object -Skip 10)) {
                if ($old -match '^[a-zA-Z0-9_-]+$') {
                    [IO.File]::Delete((Join-Path $Root "$old.jpg"))
                }
            }
            return
        }
        throw 'No usable Webb image. Desktop unchanged.'
    } finally { $lock.Dispose() }
}
if ($MyInvocation.InvocationName -ne '.') { Invoke-Rotation }
