# PowerShell wrapper for build.sh: runs it with Git Bash and passes all arguments.
#
#   .\build.ps1                               build minio for Windows -> dist\
#   .\build.ps1 --ui                          rebuild the web UI first
#   .\build.ps1 --docker mini3:dev            build a container image
#   .\build.ps1 --help                        all options
#
# Uses Git Bash explicitly: "bash" on Windows is often WSL, which has a different Go/Node.

$ErrorActionPreference = 'Stop'

$candidates = @(
    (Join-Path $env:ProgramFiles 'Git\bin\bash.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Git\bin\bash.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe')
)
$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if ($gitCmd) {
    # ...\Git\cmd\git.exe -> ...\Git\bin\bash.exe
    $candidates += Join-Path (Split-Path (Split-Path $gitCmd.Source)) 'bin\bash.exe'
}
$bash = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $bash) {
    Write-Error 'Git Bash not found. Install Git for Windows: https://git-scm.com/download/win'
}

Push-Location $PSScriptRoot
try {
    & $bash ./build.sh @args
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
