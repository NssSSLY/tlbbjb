$taskRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$taskVersion = (Get-Content -LiteralPath (Join-Path $taskRoot 'VERSION') -Raw).Trim()
if ($taskVersion -cnotmatch '^[0-9]+[.][0-9]+[.][0-9]+$') {
    throw 'VERSION must contain major.minor.patch'
}
$taskBuild = Join-Path $taskRoot ".tools\build\client-$taskVersion"
$taskStage = Join-Path $taskRoot "dist\TLBBClient-$taskVersion"
$taskOutput = Join-Path $taskRoot 'dist\packages'
$taskInstaller = Join-Path $taskOutput "TLBBClient-$taskVersion-Setup.exe"
