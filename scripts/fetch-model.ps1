<#
.SYNOPSIS
    下载并解压 Vosk 离线中文语音模型到 app/src/main/assets/model。

.DESCRIPTION
    模型（vosk-model-small-cn-0.22，约 42MB zip / 解压后约 65MB）不进 git 仓库，
    以 GitHub Release 附件形式分发。本脚本从 Release 下载并解压到
    app/src/main/assets/model，供 Android 构建时随 APK 打包。

.EXAMPLE
    pwsh scripts/fetch-model.ps1

.EXAMPLE
    pwsh scripts/fetch-model.ps1 -Source https://alphacephei.com/vosk/models/vosk-model-small-cn-0.22.zip
#>
param(
    [string]$Source = 'https://github.com/lhgj0319/esp32-car-controller-android/releases/download/model-v1/vosk-model-small-cn-0.22.zip',
    [string]$Dest   = (Join-Path $PSScriptRoot '..\app\src\main\assets\model')
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Dest = [System.IO.Path]::GetFullPath($Dest)
$tmpZip = Join-Path ([System.IO.Path]::GetTempPath()) 'vosk-model-small-cn-0.22.zip'
$tmpDir = Join-Path ([System.IO.Path]::GetTempPath()) 'vosk-model-extract'

# 已经存在就不再重复下载
if ((Test-Path (Join-Path $Dest 'am\final.mdl')) -and (Test-Path (Join-Path $Dest 'graph\Gr.fst'))) {
    Write-Host "[fetch-model] 模型已存在于 $Dest ，跳过下载。"
    exit 0
}

Write-Host "[fetch-model] 下载: $Source"
Invoke-WebRequest -Uri $Source -OutFile $tmpZip -UseBasicParsing

$hash = (Get-FileHash $tmpZip -Algorithm SHA256).Hash
Write-Host "[fetch-model] SHA256: $hash"

if (Test-Path $tmpDir) { Remove-Item $tmpDir -Recurse -Force }
Expand-Archive -Path $tmpZip -DestinationPath $tmpDir -Force

# 官方 zip 带一层顶层目录，本地 Release 附件为扁平结构，两种都兼容
$srcRoot = $tmpDir
if (-not (Test-Path (Join-Path $srcRoot 'am\final.mdl'))) {
    $inner = Get-ChildItem $tmpDir -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'am\final.mdl') } | Select-Object -First 1
    if ($inner) { $srcRoot = $inner.FullName }
}
if (-not (Test-Path (Join-Path $srcRoot 'am\final.mdl'))) {
    throw "解压后未找到 am/final.mdl，zip 结构不符合预期: $tmpZip"
}

New-Item -ItemType Directory -Force -Path $Dest | Out-Null
Copy-Item (Join-Path $srcRoot '*') -Destination $Dest -Recurse -Force

$sum = (Get-ChildItem $Dest -Recurse -File | Measure-Object -Property Length -Sum).Sum
Write-Host ("[fetch-model] 已解压到 $Dest ，共 {0:N1} MB" -f ($sum / 1MB))
