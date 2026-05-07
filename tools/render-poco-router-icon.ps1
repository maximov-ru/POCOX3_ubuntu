$ErrorActionPreference = 'Stop'

$workspace = Split-Path -Parent $PSScriptRoot
$iconDir = Join-Path $workspace 'poco-router-click'
$svgPath = Join-Path $iconDir 'poco-router.svg'
$pngPath = Join-Path $iconDir 'poco-router.png'

$chrome = Get-Command chrome -ErrorAction SilentlyContinue
if (-not $chrome) {
    $chrome = Get-Command 'C:\Program Files\Google\Chrome\Application\chrome.exe' -ErrorAction SilentlyContinue
}
if (-not $chrome) {
    throw 'Google Chrome was not found; install Chrome or adjust this script to another SVG renderer.'
}

$svgUrl = 'file:///' + ((Resolve-Path $svgPath).Path -replace '\\', '/')
$htmlPath = Join-Path ([System.IO.Path]::GetTempPath()) 'poco-router-icon-render.html'

@"
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<style>
html, body { margin: 0; width: 512px; height: 512px; overflow: hidden; background: transparent; }
img { display: block; width: 512px; height: 512px; }
</style>
</head>
<body><img src="$svgUrl" alt=""></body>
</html>
"@ | Set-Content -Path $htmlPath -Encoding UTF8

$htmlUrl = 'file:///' + ($htmlPath -replace '\\', '/')
& $chrome.Source `
    --headless=new `
    --disable-gpu `
    --no-first-run `
    --disable-extensions `
    --hide-scrollbars `
    --force-device-scale-factor=1 `
    --default-background-color=00000000 `
    --window-size=512,512 `
    --screenshot="$pngPath" `
    "$htmlUrl" | Out-Host

Get-Item $pngPath
