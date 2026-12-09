param(
 [Parameter(Mandatory=$true)][string]$GodotPath,
 [Parameter(Mandatory=$true)][string]$PythonPath,
 [string]$OutputDir = ''
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
if(-not $OutputDir){$OutputDir=Join-Path $project 'build/release'}
$OutputDir=[IO.Path]::GetFullPath($OutputDir)
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
Push-Location $project
try {
 New-Item -ItemType Directory -Path 'build/Windows' -Force | Out-Null
 & $GodotPath --headless --path $project --export-release 'Windows Desktop'
 if($LASTEXITCODE -ne 0){throw 'Godot export failed'}
 & $PythonPath -m PyInstaller --noconfirm --onefile --name XiaolinChatBridge --distpath build/Windows --workpath build/pyinstaller --specpath build --add-data "$(Join-Path $project 'personality');personality" bridge/chat_bridge.py
 if($LASTEXITCODE -ne 0){throw 'Chat bridge build failed'}
 $stage=Join-Path $project ('build/package-'+[guid]::NewGuid().ToString('N'))
 New-Item -ItemType Directory -Path $stage | Out-Null
 foreach($name in @('XiaolinPet.exe','XiaolinChatBridge.exe')){Copy-Item -LiteralPath (Join-Path $project "build/Windows/$name") -Destination $stage}
 foreach($name in @('启动小凛.cmd','启动小凛.ps1','配置DeepSeek.cmd','启动V5隔离测试.cmd')){Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $stage}
 foreach($name in @('README.md','install.ps1')){Copy-Item -LiteralPath (Join-Path $project $name) -Destination $stage}
 Copy-Item -LiteralPath (Join-Path $project 'personality') -Destination $stage -Recurse
 Copy-Item -LiteralPath (Join-Path $project 'docs') -Destination $stage -Recurse
 $zip=Join-Path $OutputDir 'XiaolinPet-5.0.0-dev.1-Windows.zip'
 Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
 & git archive --format=zip "--output=$(Join-Path $OutputDir 'XiaolinPet-5.0.0-dev.1-Source.zip')" HEAD
 if($LASTEXITCODE -ne 0){throw 'Source archive failed'}
 Get-ChildItem -LiteralPath $OutputDir -Filter '*.zip' | ForEach-Object {"$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant())  $($_.Name)"} | Set-Content -LiteralPath (Join-Path $OutputDir 'SHA256SUMS.txt') -Encoding utf8
 Write-Output "PACKAGES_READY $OutputDir"
} finally {Pop-Location}
