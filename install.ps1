param(
    [string]$LocalZip = '',
    [switch]$Startup,
    [switch]$NoLaunch
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$ZipName    = 'XiaolinPet-4.2-Windows.zip'
$Repo       = 'yuange6/xiaolin-pet'
$Release    = 'v4.2'
$BaseUrl    = "https://github.com/$Repo/releases/download/$Release"
$InstallDir = Join-Path $env:LOCALAPPDATA 'XiaolinPet'

function Info($m) { Write-Host "[小凛安装] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[小凛安装] $m" -ForegroundColor Green }
function Fail($m) { throw $m }

$tmp = Join-Path $env:TEMP ("xiaolin-install-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

try {
    $zip = Join-Path $tmp $ZipName
    if ($LocalZip -and (Test-Path -LiteralPath $LocalZip)) {
        Info "使用本地安装包：$LocalZip"
        Copy-Item -LiteralPath $LocalZip -Destination $zip -Force
    } else {
        Info "正在下载安装包（约 136 MB），请稍候..."
        Invoke-WebRequest -Uri "$BaseUrl/$ZipName" -OutFile $zip -UseBasicParsing
        Ok "下载完成"
    }

    # 校验清单下载失败不阻断安装，只跳过校验
    $expected = @{}
    try {
        $sumText = (Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -UseBasicParsing).Content
        foreach ($line in ($sumText -split "`r?`n")) {
            if ($line -match '^\s*([0-9a-fA-F]{64})\s+(.+?)\s*$') {
                $expected[$Matches[2].Trim()] = $Matches[1].ToLowerInvariant()
            }
        }
    } catch {
        Info "未能获取校验清单，跳过校验"
    }

    Info "正在解压到 $InstallDir"
    $unpack = Join-Path $tmp 'unpack'
    Expand-Archive -LiteralPath $zip -DestinationPath $unpack -Force
    $inner = Join-Path $unpack 'XiaolinPet-4.2-Windows'
    if (-not (Test-Path -LiteralPath $inner)) { $inner = $unpack }

    foreach ($exe in @('XiaolinPet.exe', 'XiaolinChatBridge.exe')) {
        $p = Join-Path $inner $exe
        if (-not (Test-Path -LiteralPath $p)) { Fail "安装包缺少 $exe" }
        if ($expected.ContainsKey($exe)) {
            $actual = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actual -ne $expected[$exe]) { Fail "$exe 校验失败，安装包可能已损坏" }
            Ok "$exe 校验通过"
        }
    }

    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    Copy-Item -Path (Join-Path $inner '*') -Destination $InstallDir -Recurse -Force
    Ok "程序已安装到 $InstallDir"

    $launcher = Join-Path $InstallDir '启动小凛.cmd'
    if (-not (Test-Path -LiteralPath $launcher)) { Fail '找不到启动脚本' }

    $shell = New-Object -ComObject WScript.Shell
    $icon = Join-Path $InstallDir 'XiaolinPet.exe'
    $targets = @(
        (Join-Path ([Environment]::GetFolderPath('Desktop')) '小凛的日常.lnk'),
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\小凛的日常.lnk')
    )
    if ($Startup) {
        $targets += (Join-Path ([Environment]::GetFolderPath('Startup')) '小凛的日常.lnk')
    }
    foreach ($lnk in $targets) {
        $sc = $shell.CreateShortcut($lnk)
        $sc.TargetPath = $launcher
        $sc.WorkingDirectory = $InstallDir
        $sc.IconLocation = "$icon,0"
        $sc.Description = '小凛的日常 · Windows 桌宠'
        $sc.Save()
    }
    Ok "已创建桌面和开始菜单快捷方式$(if ($Startup) {'，并已设置开机自启'})"

    if (-not $NoLaunch) {
        Info "正在启动小凛..."
        Start-Process -FilePath $launcher -WorkingDirectory $InstallDir
        Ok '小凛已启动'
    }
    Ok '安装完成！以后从桌面图标「小凛的日常」启动即可。'
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
