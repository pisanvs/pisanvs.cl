# pisanvs.cl/build — Next.js dev setup for Windows lab PCs
# Run:  powershell -NoP -EP Bypass -C "iex(New-Object Net.WebClient).DownloadString('https://pisanvs.cl/build.ps1')"

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

# Re-launch elevated if needed (machine-wide installs need admin)
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
  Write-Host 'Relaunching as administrator...' -ForegroundColor Yellow
  Start-Process powershell -Verb RunAs -ArgumentList '-NoExit -NoProfile -ExecutionPolicy Bypass -Command "iex(New-Object Net.WebClient).DownloadString(''https://pisanvs.cl/build.ps1'')"'
  return
}

Write-Host "`n== pisanvs.cl/build: Next.js dev setup ==`n" -ForegroundColor Cyan

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
  Write-Host 'winget not found. Install "App Installer" from the Microsoft Store, then re-run.' -ForegroundColor Red
  return
}

winget source update --disable-interactivity | Out-Null

$packages = @(
  @{ id = 'Git.Git';                    name = 'Git';            src = 'winget' },
  @{ id = 'OpenJS.NodeJS.LTS';          name = 'Node.js LTS + npm'; src = 'winget' },
  @{ id = 'Microsoft.VisualStudioCode'; name = 'VS Code';        src = 'winget' },
  @{ id = 'Google.Antigravity';         name = 'Antigravity';    src = 'winget' },
  @{ id = 'OpenAI.Codex';               name = 'Codex CLI';      src = 'winget' },
  # Codex desktop app (GUI) — ships via Microsoft Store as OpenAI's "ChatGPT" app
  @{ id = '9PLM9XGG6VKS';               name = 'Codex GUI';      src = 'msstore' }
)

$ok = @(0, -1978335189)  # success / already installed

$failed = @()
foreach ($p in $packages) {
  Write-Host "-> $($p.name)" -ForegroundColor Green
  if ($p.src -eq 'msstore') {
    # Store apps install per-user; no machine scope
    winget install --id $p.id -e --source msstore `
      --accept-package-agreements --accept-source-agreements --disable-interactivity
    if ($ok -notcontains $LASTEXITCODE) { $failed += $p.name }
  } else {
    winget install --id $p.id -e --source winget --scope machine `
      --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
    if ($ok -notcontains $LASTEXITCODE) {
      # some packages don't offer machine scope; retry without it
      winget install --id $p.id -e --source winget `
        --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
      if ($ok -notcontains $LASTEXITCODE) { $failed += $p.name }
    }
  }
}

# Pick up new PATH entries in this session
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

# Let npm-installed CLIs (npx, next, etc.) run from PowerShell
Set-ExecutionPolicy -Scope LocalMachine RemoteSigned -Force -ErrorAction SilentlyContinue

# pnpm/yarn shims via corepack (ships with Node)
if (Get-Command corepack -ErrorAction SilentlyContinue) { corepack enable 2>$null }

Write-Host "`n== Versions ==" -ForegroundColor Cyan
foreach ($c in 'git', 'node', 'npm', 'codex') {
  if (Get-Command $c -ErrorAction SilentlyContinue) {
    Write-Host ("{0,-6} {1}" -f $c, (& $c --version 2>$null | Select-Object -First 1))
  } else {
    Write-Host ("{0,-6} not on PATH yet (open a new terminal)" -f $c) -ForegroundColor Yellow
  }
}

if ($failed.Count) {
  Write-Host "`nFailed: $($failed -join ', ')" -ForegroundColor Red
} else {
  Write-Host "`nDone. Open a new terminal and run:  npx create-next-app@latest" -ForegroundColor Cyan
}
