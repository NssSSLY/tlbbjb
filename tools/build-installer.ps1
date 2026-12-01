param([switch]$UseVerifiedRelease,[switch]$IncludeZip,[switch]$ShowPaths)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'release-paths.ps1')
if($ShowPaths){
    [PSCustomObject]@{
        Version=$taskVersion
        Source=$taskRoot
        Build=$taskBuild
        Stage=$taskStage
        Installer=$taskInstaller
        InstallerExists=(Test-Path -LiteralPath $taskInstaller -PathType Leaf)
    } | ConvertTo-Json
    return
}
. (Join-Path $PSScriptRoot 'env.ps1')
. (Join-Path $PSScriptRoot 'release-python.ps1')
$taskPython=Resolve-TlbbPython
$taskCompiler=Join-Path $taskRoot '.tools\inno\compiler\ISCC.exe'
if(!(Test-Path -LiteralPath $taskCompiler -PathType Leaf)){
    throw 'Missing project-local Inno compiler: .tools\inno\compiler\ISCC.exe'
}
if(!$UseVerifiedRelease){
    & (Join-Path $PSScriptRoot 'build-client.ps1')
    & $taskPython -B (Join-Path $PSScriptRoot 'verify-release.py')
    if($LASTEXITCODE -ne 0){throw 'Native release verification failed'}
}
$taskVerification=Get-Content -LiteralPath (Join-Path $taskRoot "artifacts\release-verification-$taskVersion.json") -Raw | ConvertFrom-Json
$taskHash=(Get-FileHash -LiteralPath (Join-Path $taskStage 'TLBB.exe') -Algorithm SHA256).Hash
if($taskVerification.version -ne $taskVersion -or $taskVerification.status -ne 'pass' -or $taskVerification.sha256 -ne $taskHash){throw 'The release has not passed verification at its current hash'}
$taskEngineHash=(Get-FileHash -LiteralPath (Join-Path $taskStage 'TLBBEngine.dll') -Algorithm SHA256).Hash
if($taskVerification.engine_sha256 -ne $taskEngineHash){throw 'The engine DLL differs from the verified release'}
$taskRuntimeHash=(Get-FileHash -LiteralPath (Join-Path $taskStage 'TLBBRuntime.dll') -Algorithm SHA256).Hash
if($taskVerification.runtime_sha256 -ne $taskRuntimeHash){throw 'TLBBRuntime.dll differs from the verified release'}
& $taskPython -B (Join-Path $PSScriptRoot 'verify-original-rules.py')
if($LASTEXITCODE -ne 0){throw 'Original-rule provenance verification failed'}
& $taskPython -B (Join-Path $PSScriptRoot 'verify-daily-rules.py')
if($LASTEXITCODE -ne 0){throw 'Daily-rule completion verification failed'}
if($IncludeZip){& $taskPython -B (Join-Path $PSScriptRoot 'package-client.py') --include-zip}else{& $taskPython -B (Join-Path $PSScriptRoot 'package-client.py')}
if($LASTEXITCODE -ne 0){throw 'Package collection failed'}
& $taskCompiler '--quiet' "--define=AppVersion=$taskVersion" "--define=StageDir=$taskStage" "--define=OutputDir=$taskOutput" (Join-Path $taskRoot 'packaging\tlbb.iss')
if($LASTEXITCODE -ne 0){throw 'Installer compilation failed'}
[PSCustomObject]@{Installer=$taskInstaller;Bytes=(Get-Item -LiteralPath $taskInstaller).Length;SHA256=(Get-FileHash -LiteralPath $taskInstaller -Algorithm SHA256).Hash;Signed=$false;ExecutableSHA256=$taskHash;VerifiedRelease=$true} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $taskRoot "artifacts\installer-build-$taskVersion.json") -Encoding utf8
Write-Output "安装包已生成：$taskInstaller"
