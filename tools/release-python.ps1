function Resolve-TlbbPython {
    $candidates = Get-Command python.exe -All -CommandType Application -ErrorAction SilentlyContinue
    foreach ($candidate in $candidates) {
        $path = $candidate.Source
        # Windows may advertise a Microsoft Store alias alongside a real installation.
        if (!$path -or $path -match '[\\/]Microsoft[\\/]WindowsApps[\\/]') { continue }
        & $path -B -I -c 'import sys; sys.exit(sys.version_info < (3, 11))'
        if ($LASTEXITCODE -eq 0) { return $path }
    }
    throw 'Python 3.11 or later is required on PATH. The Microsoft Store python.exe alias is not a Python installation.'
}
