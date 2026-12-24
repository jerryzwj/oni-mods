<#
    缺氧 Mod 一键安装脚本  /  Oxygen Not Included mod installer
    仓库: https://github.com/jerryzwj/oni-mods

    最简用法（在 PowerShell 里粘贴一行，自带下载重试，全部默认 mod 装到自动找到的目录）:
        $f="$env:TEMP\oni-install.ps1"; foreach($i in 1..5){ try{ irm https://raw.githubusercontent.com/jerryzwj/oni-mods/main/install.ps1 -OutFile $f -TimeoutSec 45; break }catch{ Start-Sleep 3 } }; powershell -ExecutionPolicy Bypass -File $f

    纯管道版（本文件带 UTF-8 BOM，直接 | iex 会报 Unexpected attribute 'CmdletBinding'，必须先去掉 BOM）:
        iex ((irm https://raw.githubusercontent.com/jerryzwj/oni-mods/main/install.ps1) -replace '^\uFEFF','')

    带参数用法（先下载再运行）:
        irm https://raw.githubusercontent.com/jerryzwj/oni-mods/main/install.ps1 -OutFile "$env:TEMP\oni-install.ps1"
        powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -Path "D:\Documents\Klei\OxygenNotIncluded\mods\Local"
        powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -Only RadiationTile,FilteredGasPump
        powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -List

    参数:
        -Path             指定 mods\Local 目录（不填则自动搜索）
        -Only             只装指定 mod（用英文 ID，逗号分隔）
        -IncludeOptional  连备选 mod 一起装（GasPumpFilter，与 FilteredGasPump 二选一）
        -List             只列出仓库里有哪些 mod，不安装
        -Wait             游戏正在运行时，等它退出后再装（最多等 10 分钟）
        -Branch           指定分支，默认 main

    注意: 本脚本只放文件，绝不修改 mods.json。装完请自己进 设置 → 模组 勾选，然后重启游戏。
#>
[CmdletBinding()]
param(
    [string]   $Path,
    [string[]] $Only,
    [switch]   $IncludeOptional,
    [switch]   $List,
    [switch]   $Wait,
    [string]   $Branch = 'main'
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

$Repo    = 'jerryzwj/oni-mods'
$RawBase = "https://raw.githubusercontent.com/$Repo/$Branch"

function Write-Head($t) { Write-Host ''; Write-Host $t -ForegroundColor Cyan }
function Write-Ok($t)   { Write-Host "  [OK]   $t" -ForegroundColor Green }
function Write-Warn2($t){ Write-Host "  [!]    $t" -ForegroundColor Yellow }
function Write-Err2($t) { Write-Host "  [FAIL] $t" -ForegroundColor Red }

function Get-WebBytes([string]$url) {
    $last = $null
    for ($i = 1; $i -le 4; $i++) {
        try {
            $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 60
            if ($r.Content -is [string]) { return [System.Text.Encoding]::UTF8.GetBytes($r.Content) }
            return $r.Content
        } catch {
            $last = $_
            if ($i -lt 4) { Start-Sleep -Seconds (2 * $i) }
        }
    }
    throw $last.Exception
}

# raw.githubusercontent.com 经常首一两次超时，下载统一带重试
function Save-WebFile([string]$url, [string]$dest) {
    $last = $null
    for ($i = 1; $i -le 4; $i++) {
        try {
            Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 120
            return
        } catch {
            $last = $_
            if ($i -lt 4) { Start-Sleep -Seconds (2 * $i) }
        }
    }
    throw $last.Exception
}

function Get-Sha256([string]$file) {
    return (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLower()
}

# ---------- 找 mods\Local ----------
function Find-ModsRoot {
    $cands = New-Object System.Collections.ArrayList
    $docs = [Environment]::GetFolderPath('MyDocuments')
    if ($docs) { [void]$cands.Add((Join-Path $docs 'Klei\OxygenNotIncluded\mods\Local')) }
    foreach ($drive in @('C','D','E','F')) {
        [void]$cands.Add("${drive}:\Documents\Klei\OxygenNotIncluded\mods\Local")
        [void]$cands.Add("${drive}:\Users\$env:USERNAME\Documents\Klei\OxygenNotIncluded\mods\Local")
    }
    if ($env:USERPROFILE) {
        [void]$cands.Add((Join-Path $env:USERPROFILE 'Documents\Klei\OxygenNotIncluded\mods\Local'))
        [void]$cands.Add((Join-Path $env:USERPROFILE 'OneDrive\Documents\Klei\OxygenNotIncluded\mods\Local'))
    }
    # 已经存在的优先
    foreach ($c in $cands) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    # 都没建过：退回「我的文档」下的标准路径，稍后自动创建
    if ($docs) { return (Join-Path $docs 'Klei\OxygenNotIncluded\mods\Local') }
    return $null
}

Write-Host ''
Write-Host '=== 缺氧 Mod 一键安装 ===' -ForegroundColor Cyan
Write-Host "仓库 $Repo  分支 $Branch"

# ---------- 拉清单 ----------
Write-Head '1. 读取仓库清单'
try {
    $manifestBytes = Get-WebBytes "$RawBase/manifest.json"
    $manifest = [System.Text.Encoding]::UTF8.GetString($manifestBytes) | ConvertFrom-Json
} catch {
    Write-Err2 "下载 manifest.json 失败：$($_.Exception.Message)"
    Write-Host '  检查网络能否访问 raw.githubusercontent.com，或用 -Branch 指定其它分支。'
    return
}
Write-Ok "清单就绪：共 $($manifest.mods.Count) 个 mod，适配游戏构建 $($manifest.gameBuild)，更新于 $($manifest.updated)"

# ---------- 挑选要装的 ----------
$selected = @()
foreach ($m in $manifest.mods) {
    if ($Only -and ($Only -notcontains $m.id)) { continue }
    if ($m.optional -and -not $IncludeOptional -and -not ($Only -and ($Only -contains $m.id))) { continue }
    $selected += $m
}

if ($List) {
    Write-Head '仓库内 mod 列表'
    foreach ($m in $manifest.mods) {
        $tag = if ($m.optional) { '备选' } else { '默认' }
        Write-Host ("  {0,-20} {1,-12} v{2,-8} [{3}]  {4}" -f $m.id, $m.title, $m.version, $tag, $m.desc)
    }
    Write-Host ''
    Write-Host '只装其中几个： -Only RadiationTile,FilteredGasPump'
    return
}

if ($selected.Count -eq 0) {
    Write-Warn2 '没有匹配的 mod。用 -List 看看有哪些 ID。'
    return
}

# ---------- 定位安装目录 ----------
Write-Head '2. 定位安装目录'
if (-not $Path) { $Path = Find-ModsRoot }
if (-not $Path) {
    Write-Err2 '找不到 Klei 目录，请用 -Path 手动指定 mods\Local 的完整路径。'
    return
}
Write-Ok $Path
if (-not (Test-Path -LiteralPath $Path)) {
    New-Item -ItemType Directory -Force -Path $Path | Out-Null
    Write-Warn2 '目录原本不存在，已新建（如果游戏从没启动过，建议先启动一次游戏再装）。'
}

# ---------- 游戏占用检测 ----------
Write-Head '3. 检查游戏是否占用文件'
$proc = Get-Process -Name 'OxygenNotIncluded' -ErrorAction SilentlyContinue
if ($proc) {
    if ($Wait) {
        Write-Warn2 '游戏正在运行，等待它退出（最多 10 分钟）…'
        $deadline = (Get-Date).AddMinutes(10)
        while ((Get-Process -Name 'OxygenNotIncluded' -ErrorAction SilentlyContinue) -and ((Get-Date) -lt $deadline)) {
            Start-Sleep -Seconds 3
        }
        if (Get-Process -Name 'OxygenNotIncluded' -ErrorAction SilentlyContinue) {
            Write-Err2 '等待超时，游戏仍在运行。请先退出游戏再重跑。'
            return
        }
        Write-Ok '游戏已退出，继续安装。'
    } else {
        Write-Err2 '游戏正在运行，dll 会被占用导致覆盖失败。'
        Write-Host '  请先退出游戏再重跑；或加 -Wait 让脚本等你退出。'
        return
    }
} else {
    Write-Ok '游戏未运行，可以安全覆盖。'
}

# ---------- 下载安装 ----------
Write-Head '4. 下载并安装'
$tmp = Join-Path $env:TEMP ("oni-mods-" + [Guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

$okCount = 0; $failCount = 0; $results = @()
foreach ($m in $selected) {
    $stage = Join-Path $tmp $m.id
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    $bad = $false

    foreach ($f in $m.files) {
        $url  = "$RawBase/mods/$($m.id)/$($f.name)"
        $dest = Join-Path $stage $f.name
        try {
            Save-WebFile $url $dest
        } catch {
            Write-Err2 "$($m.id)/$($f.name) 下载失败：$($_.Exception.Message)"
            $bad = $true; break
        }
        $got = Get-Sha256 $dest
        if ($got -ne $f.sha256) {
            Write-Err2 "$($m.id)/$($f.name) 校验不符（期望 $($f.sha256.Substring(0,12))…，实得 $($got.Substring(0,12))…）"
            $bad = $true; break
        }
        $len = (Get-Item -LiteralPath $dest).Length
        if ($len -ne $f.size) {
            Write-Err2 "$($m.id)/$($f.name) 字节数不符（期望 $($f.size)，实得 $len）"
            $bad = $true; break
        }
    }
    if ($bad) { $failCount++; $results += @{ id=$m.id; title=$m.title; state='失败' }; continue }

    $target = Join-Path $Path $m.id
    try {
        if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $target | Out-Null
        Copy-Item -Path (Join-Path $stage '*') -Destination $target -Force
    } catch {
        Write-Err2 "$($m.id) 写入失败：$($_.Exception.Message)"
        $failCount++; $results += @{ id=$m.id; title=$m.title; state='失败' }; continue
    }

    # 回读核验
    $verified = $true
    foreach ($f in $m.files) {
        $p = Join-Path $target $f.name
        if (-not (Test-Path -LiteralPath $p)) { $verified = $false; break }
        if ((Get-Sha256 $p) -ne $f.sha256) { $verified = $false; break }
    }
    if ($verified) {
        $okCount++
        $results += @{ id=$m.id; title=$m.title; state='成功' }
        Write-Ok ("{0,-20} {1,-14} v{2}" -f $m.id, $m.title, $m.version)
    } else {
        $failCount++
        $results += @{ id=$m.id; title=$m.title; state='校验失败' }
        Write-Err2 "$($m.id) 安装后回读校验不通过"
    }
}

Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue

# ---------- 汇总 ----------
Write-Head '5. 结果'
Write-Host "  成功 $okCount 个，失败 $failCount 个"
if ($failCount -gt 0) {
    foreach ($r in $results) { if ($r.state -ne '成功') { Write-Warn2 "$($r.id) $($r.title) -> $($r.state)" } }
}
Write-Host ''
Write-Host '接下来要你自己做（脚本不会替你改 mods.json）：' -ForegroundColor Cyan
Write-Host '  1) 启动游戏 → 设置 → 模组'
Write-Host '  2) 勾选刚装的 mod'
Write-Host '  3) 按提示重启游戏，进存档即可生效'
Write-Host ''
Write-Host "安装目录：$Path"
Write-Host ''
