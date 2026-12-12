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
 if(@(& git status --porcelain).Count -gt 0){throw 'Commit reviewed source changes before creating a source archive.'}
 $versionMatch=[regex]::Match((Get-Content -LiteralPath (Join-Path $project 'project.godot') -Raw),'config/version="([0-9A-Za-z.-]+)"')
 if(-not $versionMatch.Success){throw 'Missing package version'}
 $packageVersion=$versionMatch.Groups[1].Value
 New-Item -ItemType Directory -Path 'build/Windows' -Force | Out-Null
 Set-Content -LiteralPath (Join-Path $project 'build/.gdignore') -Value ''
 & $GodotPath --headless --path $project --export-release 'Windows Desktop'
 if($LASTEXITCODE -ne 0){throw 'Godot export failed'}
 & $PythonPath -m PyInstaller --noconfirm --onefile --name XiaolinChatBridge --distpath build/Windows --workpath build/pyinstaller --specpath build --add-data "$(Join-Path $project 'personality');personality" bridge/chat_bridge.py
 if($LASTEXITCODE -ne 0){throw 'Chat bridge build failed'}
 $stage=Join-Path $project ('build/package-'+[guid]::NewGuid().ToString('N'))
 New-Item -ItemType Directory -Path $stage | Out-Null
 @{version=$packageVersion;source_commit=(& git rev-parse HEAD).Trim()} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage 'version.json') -Encoding utf8
 foreach($name in @('XiaolinPet.exe','XiaolinChatBridge.exe')){Copy-Item -LiteralPath (Join-Path $project "build/Windows/$name") -Destination $stage}
 foreach($name in @('启动小凛.cmd','启动小凛.ps1','配置DeepSeek.cmd','启动V5隔离测试.cmd')){Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $stage}
 foreach($name in @('README.md','install.ps1')){Copy-Item -LiteralPath (Join-Path $project $name) -Destination $stage}
 Copy-Item -LiteralPath (Join-Path $project 'personality') -Destination $stage -Recurse
 Copy-Item -LiteralPath (Join-Path $project 'docs') -Destination $stage -Recurse
 $zip=Join-Path $OutputDir "XiaolinPet-$packageVersion-Windows.zip"
 Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
 & git archive --format=zip "--output=$(Join-Path $OutputDir "XiaolinPet-$packageVersion-Source.zip")" HEAD
 if($LASTEXITCODE -ne 0){throw 'Source archive failed'}
 $lines=Get-ChildItem -LiteralPath $OutputDir -Filter '*.zip' | ForEach-Object {"$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant())  $($_.Name)"}
 [IO.File]::WriteAllText((Join-Path $OutputDir 'SHA256SUMS.txt'),(($lines -join "`n")+"`n"),[Text.UTF8Encoding]::new($false))
 Write-Output "PACKAGES_READY $OutputDir"
} finally {Pop-Location}
