#requires -Version 7.4
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:TEMP "webb-test-$([guid]::NewGuid())"
. "$PSScriptRoot\Webb.ps1" -Root $dir
function Request-Webb { throw 'Unexpected network request' }
function Set-WebbDesktop($File) { $script:lastFile = $File }
$sample = "id: 'test1', title: 'Nebula', width: 6000, height: 4000"
foreach ($bad in 'Annotated','Spectrum','Collage','Compass','Location of star','Artist concept') {
    if (Read-Gallery $sample.Replace('Nebula',$bad)) { throw "Accepted $bad" }
}
if ((Read-Gallery $sample.Replace('6000','4600')) -or
    (Read-Gallery $sample.Replace('4000','2559')) -or
    (Read-Gallery $sample.Replace('4000','9000'))) { throw 'Invalid dimensions' }
$items = @(foreach ($n in 1..12) { Read-Gallery $sample.Replace('test1',"test$n") })
if ($items.Count -ne 12) { throw 'Parser failed' }
[IO.Directory]::CreateDirectory($dir) | Out-Null
try {
    Save-Json "$dir\catalog.json" $items
    foreach ($item in $items) { [IO.File]::WriteAllText("$dir\$($item.id).jpg",'mock') }
    $Preview = $true
    Invoke-Rotation | Out-Null
    if ($script:lastFile -or (Test-Path "$dir\recent.json")) { throw 'Preview changed state' }
    $Preview = $false
    1..11 | ForEach-Object {
        $prior = $recentIds
        Invoke-Rotation | Out-Null
        $recentIds = @(Get-Content -Raw "$dir\recent.json" | ConvertFrom-Json)
        if ($recentIds[0] -in $prior -or $script:lastFile -ne "$dir\$($recentIds[0]).jpg") {
            throw 'Rotation failed'
        }
    }
    if ($recentIds.Count -ne 10 -or (Get-ChildItem "$dir\*.jpg").Count -ne 11) { throw 'Retention failed' }
    'Webb tests passed'
} finally {
    foreach ($item in $items) { [IO.File]::Delete("$dir\$($item.id).jpg") }
    foreach ($file in 'catalog.json','recent.json','rotation.lock') { [IO.File]::Delete("$dir\$file") }
    [IO.Directory]::Delete($dir)
}
