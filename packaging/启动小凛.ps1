param([switch]$Preview)
if($Preview){
 $previewData=Join-Path $env:LOCALAPPDATA 'XiaolinPetPreview/UserData'
 New-Item -ItemType Directory -Path $previewData -Force | Out-Null
 $env:APPDATA=$previewData
}
$ErrorActionPreference = 'Stop'
$bridgePath = Join-Path $PSScriptRoot 'XiaolinChatBridge.exe'
$petPath = Join-Path $PSScriptRoot 'XiaolinPet.exe'
if (-not (Test-Path -LiteralPath $bridgePath)) { throw '找不到聊天桥接程序。' }
if (-not (Test-Path -LiteralPath $petPath)) { throw '找不到小凛桌宠程序。' }
$bridge = Start-Process -FilePath $bridgePath -PassThru -WindowStyle Hidden
try {
    $pet = Start-Process -FilePath $petPath -PassThru
    Wait-Process -Id $pet.Id
} finally {
    if ($bridge -and -not $bridge.HasExited) {
        & taskkill.exe /PID $bridge.Id /T /F | Out-Null
    }
}
