param(
    [string]$LocalZip = '',
    [switch]$Startup,
    [switch]$NoLaunch,
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'XiaolinPet'),
    [switch]$NoShortcuts
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Repo       = 'yuange6/xiaolin-pet'
$InstallDir = [IO.Path]::GetFullPath($InstallDir)

function Compare-PetVersion([string]$Left,[string]$Right) {
    $keys = foreach ($value in @($Left,$Right)) {
        if ($value -notmatch '^(\d+\.\d+\.\d+)(?:-rc\.(\d+))?$') { throw "未知版本格式 $value" }
        [pscustomobject]@{ Core=[version]$Matches[1]; Rank=if ($Matches[2]) { [long]$Matches[2] } else { [long]::MaxValue } }
    }
    $order=$keys[0].Core.CompareTo($keys[1].Core)
    if ($order -ne 0) { return $order }
    return $keys[0].Rank.CompareTo($keys[1].Rank)
}

function Info($m) { Write-Host "[小凛安装] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[小凛安装] $m" -ForegroundColor Green }
function Fail($m) { throw $m }

# ---------- 1. 确定要安装的版本与下载地址 ----------
$ReleaseTag = ''
$ZipName    = ''
$DownloadUrl = ''
$SumUrl     = ''

if ($LocalZip -and -not (Test-Path -LiteralPath $LocalZip -PathType Leaf)) {
    Fail "本地安装包不存在或不是文件：$LocalZip"
}
if ($LocalZip) {
    Info "使用本地安装包：$LocalZip"
} else {
    # 通过 releases/latest 的重定向拿最新 tag（不依赖 API，无速率限制）
    try {
        $req = [System.Net.HttpWebRequest]::Create("https://github.com/$Repo/releases/latest")
        $req.Method = 'GET'
        $req.AllowAutoRedirect = $false
        $req.UserAgent = 'xiaolin-installer'
        try {
            $resp = $req.GetResponse()
        } catch [System.Net.WebException] {
            # 关闭重定向时 302 会抛异常，响应对象里带着 Location
            $resp = $_.Exception.Response
        }
        $loc = ''
        if ($resp) {
            try { $loc = [string]$resp.Headers['Location'] } catch { $loc = '' }
            if (-not $loc) { $loc = [string]$resp.ResponseUri.AbsoluteUri }
            $resp.Close()
        }
        if ($loc -match '/releases/tag/([^/?#]+)') {
            $ReleaseTag = $Matches[1]
        } else {
            throw '无法解析版本号'
        }
        Info "发现最新版本：$ReleaseTag"
    } catch {
        Fail '无法查询最新版本，请稍后重试或使用已下载的本地安装包。当前安装保持不变。'
    }
    # 安装包命名规则：XiaolinPet-<去掉v的版本号>-Windows.zip
    $ver      = $ReleaseTag.TrimStart('v')
    $installedManifest = Join-Path $InstallDir 'version.json'
    if (Test-Path -LiteralPath $installedManifest) {
        try {
            $installedVersion = (Get-Content -LiteralPath $installedManifest -Raw | ConvertFrom-Json).version
            if ((Compare-PetVersion $ver $installedVersion) -lt 0) { Ok "本机版本 $installedVersion 高于公开版本 $ver，保留当前安装。"; return }
        } catch { Fail '无法校验本机版本信息，停止自动覆盖。请使用明确选择的本地安装包。' }
    }
    $ZipName  = "XiaolinPet-$ver-Windows.zip"
    $base     = "https://github.com/$Repo/releases/download/$ReleaseTag"
    $DownloadUrl = "$base/$ZipName"
    $SumUrl      = "$base/SHA256SUMS.txt"
}

$tmp = Join-Path $env:TEMP ("xiaolin-install-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

try {
    # ---------- 2. 获取安装包 ----------
    $zip = Join-Path $tmp $(if ($ZipName) { $ZipName } else { 'xiaolin.zip' })
    if ($LocalZip -and (Test-Path -LiteralPath $LocalZip)) {
        Copy-Item -LiteralPath $LocalZip -Destination $zip -Force
    } else {
        Info "正在下载安装包，请稍候..."
        Invoke-WebRequest -Uri $DownloadUrl -OutFile $zip -UseBasicParsing
        Ok "下载完成"
    }

    # ---------- 3. 下载包必须通过发布校验 ----------
    $expected = @{}
    if ($SumUrl) {
        try {
            # GitHub may serve .txt assets as application/octet-stream.
            $sumFile = Join-Path $tmp 'SHA256SUMS.txt'
            Invoke-WebRequest -Uri $SumUrl -UseBasicParsing -OutFile $sumFile
            $sumText = [System.IO.File]::ReadAllText($sumFile, [System.Text.Encoding]::UTF8)
            foreach ($line in ($sumText -split "`r?`n")) {
                if ($line -match '^\s*([0-9a-fA-F]{64})\s+(.+?)\s*$') {
                    $expected[$Matches[2].Trim().TrimStart('*')] = $Matches[1].ToLowerInvariant()
                }
            }
        } catch {
            Fail '未能获取发布校验清单，安装已停止，当前安装保持不变。'
        }
        if (-not $expected.ContainsKey($ZipName)) { Fail "校验清单缺少 $ZipName" }
        $archiveHash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($archiveHash -ne $expected[$ZipName]) { Fail '安装包校验失败，当前安装保持不变。' }
        Ok '安装包 SHA256 校验通过'
    }

    # ---------- 4. 解压 ----------
    $unpack = Join-Path $tmp 'unpack'
    Expand-Archive -LiteralPath $zip -DestinationPath $unpack -Force
    # 找出真正装着 EXE 的那一层目录（zip 内可能有一层同名文件夹）
    $inner = $unpack
    if (Test-Path -LiteralPath (Join-Path $unpack 'XiaolinPet.exe')) {
        $inner = $unpack
    } else {
        $candidates = @(Get-ChildItem -LiteralPath $unpack -Directory -Recurse)
        foreach ($c in $candidates) {
            if (Test-Path -LiteralPath (Join-Path $c.FullName 'XiaolinPet.exe')) {
                $inner = $c.FullName
                break
            }
        }
    }
    foreach ($exe in @('XiaolinPet.exe', 'XiaolinChatBridge.exe')) {
        $p = Join-Path $inner $exe
        if (-not (Test-Path -LiteralPath $p)) { Fail "安装包缺少 $exe" }
        if ($expected.ContainsKey($exe)) {
            $actual = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actual -ne $expected[$exe]) { Fail "$exe 校验失败，安装包可能已损坏" }
            Ok "$exe 校验通过"
        }
    }

    # ---------- 5. 关闭旧版本进程（更新时必须，否则文件被占用） ----------
    foreach ($procName in @('XiaolinPet', 'XiaolinChatBridge')) {
        $procs = @(Get-Process -Name $procName -ErrorAction SilentlyContinue)
        foreach ($proc in $procs) {
            # An isolated test install must never stop the user's other install.
            try { $processPath = [IO.Path]::GetFullPath($proc.Path) } catch { continue }
            if (-not $processPath.StartsWith($InstallDir.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { continue }
            Info "检测到正在运行的 $procName（PID $($proc.Id)），正在关闭..."
            try { Stop-Process -Id $proc.Id -Force -ErrorAction Stop } catch { }
        }
    }
    # 等待进程真正退出，最多 5 秒
    for ($i = 0; $i -lt 10; $i++) {
        $still = @(Get-Process -Name XiaolinPet,XiaolinChatBridge -ErrorAction SilentlyContinue)
        if ($still.Count -eq 0) { break }
        Start-Sleep -Milliseconds 500
    }

    # ---------- 6. 覆盖安装（合并复制，保留 deepseek-key.dpapi） ----------
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    $copied = $false
    for ($i = 0; $i -lt 5 -and -not $copied; $i++) {
        try {
            foreach ($entry in Get-ChildItem -LiteralPath $inner) {
                if ($entry.Name -eq 'personality' -and $entry.PSIsContainer) {
                    foreach ($sourceFile in Get-ChildItem -LiteralPath $entry.FullName -File -Recurse) {
                        $relative = $sourceFile.FullName.Substring($entry.FullName.Length).TrimStart('\')
                        $targetFile = Join-Path (Join-Path $InstallDir 'personality') $relative
                        if (-not (Test-Path -LiteralPath $targetFile)) {
                            New-Item -ItemType Directory -Path (Split-Path -Parent $targetFile) -Force | Out-Null
                            Copy-Item -LiteralPath $sourceFile.FullName -Destination $targetFile -ErrorAction Stop
                        }
                    }
                } else {
                    Copy-Item -LiteralPath $entry.FullName -Destination $InstallDir -Recurse -Force -ErrorAction Stop
                }
            }
            $copied = $true
        } catch {
            if ($i -eq 4) { Fail "覆盖安装失败：$($_.Exception.Message)" }
            Start-Sleep -Milliseconds 800
        }
    }
    if ($LocalZip) {
        $ReleaseTag = '本地安装包'
        $manifestPath = Join-Path $InstallDir 'version.json'
        if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
            try {
                $v = (Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json).version
                if ($v -match '^[0-9A-Za-z.-]+$') { $ReleaseTag = $v }
            } catch { Write-Warning '无法读取本地版本号' }
        }
    }
    Ok "程序已安装到 $InstallDir（$ReleaseTag）"

    # ---------- 7. 快捷方式：已存在则不动，指向固定安装目录 ----------
    $launcher = Join-Path $InstallDir '启动小凛.cmd'
    if (-not (Test-Path -LiteralPath $launcher)) { Fail '找不到启动脚本' }

    if (-not $NoShortcuts) {
    $shell = New-Object -ComObject WScript.Shell
    $icon  = Join-Path $InstallDir 'XiaolinPet.exe'
    $desktopLnk = Join-Path ([Environment]::GetFolderPath('Desktop')) '小凛的日常.lnk'
    $menuLnk    = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\小凛的日常.lnk'
    foreach ($lnk in @($desktopLnk, $menuLnk)) {
        if (-not (Test-Path -LiteralPath $lnk)) {
            $sc = $shell.CreateShortcut($lnk)
            $sc.TargetPath = $launcher
            $sc.WorkingDirectory = $InstallDir
            $sc.IconLocation = "$icon,0"
            $sc.Description = '小凛的日常 · Windows 桌宠'
            $sc.Save()
        }
    }
    if ($Startup) {
        $startupLnk = Join-Path ([Environment]::GetFolderPath('Startup')) '小凛的日常.lnk'
        $sc = $shell.CreateShortcut($startupLnk)
        $sc.TargetPath = $launcher
        $sc.WorkingDirectory = $InstallDir
        $sc.IconLocation = "$icon,0"
        $sc.Save()
        Ok '已设置开机自启'
    }

    }

    # ---------- 8. 启动 ----------
    if (-not $NoLaunch) {
        Info "正在启动小凛..."
        Start-Process -FilePath $launcher -WorkingDirectory $InstallDir -WindowStyle Hidden
        Ok '小凛已启动'
    }
    Ok '完成！以后每次运行同一条命令即可升级到最新版，Key 和存档都不会丢。'
} finally {
    $resolvedTemp = [IO.Path]::GetFullPath($tmp)
    $tempParent = [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')
    if ((Split-Path -Parent $resolvedTemp).TrimEnd('\') -eq $tempParent -and (Split-Path -Leaf $resolvedTemp) -match '^xiaolin-install-[0-9a-f]{32}$') {
        Remove-Item -LiteralPath $resolvedTemp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
