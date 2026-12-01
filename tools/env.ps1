# Dot-source to activate tools only in the current PowerShell process.
$taskWorkspace = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$taskTools = Join-Path $taskWorkspace '.tools'
# Keep build subprocess temporary files and package caches inside this project.
# These assignments affect only this PowerShell process and its children.
$taskTemp = Join-Path $taskTools 'temp'
$taskPipCache = Join-Path $taskTools 'cache\pip'
$taskPythonCache = Join-Path $taskTools 'cache\pycache'
foreach ($taskDirectory in @($taskTemp, $taskPipCache, $taskPythonCache)) {
    New-Item -ItemType Directory -Path $taskDirectory -Force | Out-Null
}
$env:TEMP = $taskTemp
$env:TMP = $taskTemp
$env:PIP_CACHE_DIR = $taskPipCache
$env:PYTHONPYCACHEPREFIX = $taskPythonCache
$env:TLBB_QT_ROOT = Join-Path $taskTools 'Qt\6.8.3\mingw_64'
$env:TLBB_MINGW_ROOT = Join-Path $taskTools 'Qt\Tools\mingw1310_64'
$env:TLBB_LUA_SOURCE = Join-Path $taskTools 'src\lua-5.4.9'
$taskBins = @(
    (Join-Path $taskTools 'cmake\bin'),
    (Join-Path $taskTools 'ninja'),
    (Join-Path $env:TLBB_MINGW_ROOT 'bin'),
    (Join-Path $env:TLBB_QT_ROOT 'bin')
)
foreach ($taskBin in $taskBins) {
    if (!(Test-Path -LiteralPath $taskBin)) { throw "Missing build tool directory: $taskBin" }
}
$taskExisting = @($env:PATH -split ';' | Where-Object { $_ -and $_ -notin $taskBins })
$env:PATH = ($taskBins + $taskExisting) -join ';'
$env:CMAKE_PREFIX_PATH = $env:TLBB_QT_ROOT

# The GCC front ends under libexec also import this DLL. Keep a copy beside
# them so the Windows loader can find it even when the child PATH is filtered.
$taskGcc = Join-Path $env:TLBB_MINGW_ROOT 'bin\g++.exe'
$taskCompilerFrontend = & $taskGcc -print-prog-name=cc1plus
if ($LASTEXITCODE -ne 0 -or !$taskCompilerFrontend) {
    throw 'Failed to locate the project MinGW C++ compiler frontend.'
}
$taskFrontendPath = [IO.Path]::GetFullPath($taskCompilerFrontend)
$taskLibexec = (Join-Path $env:TLBB_MINGW_ROOT 'libexec') + [IO.Path]::DirectorySeparatorChar
if (!$taskFrontendPath.StartsWith($taskLibexec, [StringComparison]::OrdinalIgnoreCase) -or
    !(Test-Path -LiteralPath $taskFrontendPath -PathType Leaf)) {
    throw "Project MinGW compiler frontend not found: $taskFrontendPath"
}
function Copy-TlbbMinGwDependency([string]$name, [string]$directory) {
    $source = Join-Path (Join-Path $env:TLBB_MINGW_ROOT 'bin') $name
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Project MinGW dependency not found: $source"
    }
    $target = Join-Path $directory $name
    if (!(Test-Path -LiteralPath $target -PathType Leaf)) {
        Copy-Item -LiteralPath $source -Destination $target -ErrorAction Stop
    }
}

Copy-TlbbMinGwDependency 'libwinpthread-1.dll' (Split-Path -Parent $taskFrontendPath)
# Qt's rcc and windeployqt also load these from Qt6Core.dll.
$taskQtBin = Join-Path $env:TLBB_QT_ROOT 'bin'
foreach ($taskDll in @('libgcc_s_seh-1.dll', 'libstdc++-6.dll', 'libwinpthread-1.dll')) {
    Copy-TlbbMinGwDependency $taskDll $taskQtBin
}
