param([Parameter(Mandatory=$true)][string]$WorkDir)
$ErrorActionPreference='Stop'
$project=Split-Path -Parent $PSScriptRoot
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $project 'install.ps1'),[ref]$null,[ref]$null)
$fn=$ast.Find({param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Compare-PetVersion'},$true)
. ([scriptblock]::Create($fn.Extent.Text))
$versions='5.0.0','5.0.1-rc.1','5.0.1-rc.2','5.0.1-rc.10','5.0.1','5.0.2-rc.1'
foreach ($a in $versions) {
 foreach ($b in $versions) {
  if ([math]::Sign((Compare-PetVersion $a $b)) -ne [math]::Sign($versions.IndexOf($a)-$versions.IndexOf($b))) { throw "$a vs $b" }
 }
}
Write-Output 'VERSION_ORDER 36/36'
$rejected=$false
try {
 & (Join-Path $project 'install.ps1') -LocalZip (Join-Path $WorkDir 'missing.zip') -InstallDir (Join-Path $WorkDir 'missing-install') -NoShortcuts -NoLaunch
} catch {
 if ($_.Exception.Message -notmatch 'missing.zip') { throw }
 $rejected=$true
}
if (-not $rejected) { throw 'Missing local archive was accepted' }
$stage=Join-Path $WorkDir 'fixture'
$target=Join-Path $WorkDir 'installed'
New-Item -ItemType Directory -Path (Join-Path $stage 'personality') -Force | Out-Null
foreach($name in @('XiaolinPet.exe','XiaolinChatBridge.exe','启动小凛.cmd')) {
 Set-Content -LiteralPath (Join-Path $stage $name) -Value 'installer test fixture v1'
}
Set-Content -LiteralPath (Join-Path $stage 'personality/identity.md') -Value 'initial identity'
$zip=Join-Path $WorkDir 'fixture-v1.zip'
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
& (Join-Path $project 'install.ps1') -LocalZip $zip -InstallDir $target -NoShortcuts -NoLaunch
Set-Content -LiteralPath (Join-Path $target 'personality/identity.md') -Value 'user edited identity'
Set-Content -LiteralPath (Join-Path $target 'deepseek-key.dpapi') -Value 'synthetic sentinel'
Set-Content -LiteralPath (Join-Path $stage 'personality/identity.md') -Value 'new default identity'
Set-Content -LiteralPath (Join-Path $stage 'personality/new-module.json') -Value '{}'
Set-Content -LiteralPath (Join-Path $stage 'XiaolinPet.exe') -Value 'installer test fixture v2'
$zip=Join-Path $WorkDir 'fixture-v2.zip'
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
& (Join-Path $project 'install.ps1') -LocalZip $zip -InstallDir $target -NoShortcuts -NoLaunch
if((Get-Content -LiteralPath (Join-Path $target 'personality/identity.md') -Raw).Trim() -ne 'user edited identity'){throw 'Edited personality overwritten'}
if((Get-Content -LiteralPath (Join-Path $target 'deepseek-key.dpapi') -Raw).Trim() -ne 'synthetic sentinel'){throw 'User data changed'}
if(-not (Test-Path -LiteralPath (Join-Path $target 'personality/new-module.json'))){throw 'New module not installed'}
if((Get-Content -LiteralPath (Join-Path $target 'XiaolinPet.exe') -Raw).Trim() -ne 'installer test fixture v2'){throw 'Binary not updated'}
Write-Output 'INSTALLER_FIXTURE_RESULT 5/5'
