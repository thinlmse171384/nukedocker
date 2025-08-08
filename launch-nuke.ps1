# launch-nuke.ps1
param(
    [string]$ProjectPath = "C:\DockerNuke\projects",
    [string]$ConfigPath = "C:\DockerNuke\nuke_config"
)

# Kiểm tra Docker đang chạy
try {
    docker info | Out-Null
} catch {
    Write-Host "ERROR: Docker Desktop is not running. Please start Docker Desktop first." -ForegroundColor Red
    exit 1
}

# Kiểm tra VcXsrv
$vcxsrv = Get-Process -Name "vcxsrv" -ErrorAction SilentlyContinue
if (-not $vcxsrv) {
    Write-Host "WARNING: VcXsrv is not running. Starting VcXsrv..." -ForegroundColor Yellow
    # Ensure your .xlaunch enables: -ac (Disable access control) and TCP listening.
    # Alternatively, launch with explicit args:
    # Start-Process -FilePath "C:\Program Files\VcXsrv\vcxsrv.exe" -ArgumentList ":0 -multiwindow -clipboard -ac -nowgl"
    Start-Process -FilePath "C:\DockerNuke\nuke-config.xlaunch" -WindowStyle Hidden
    Start-Sleep -Seconds 3
}

# Use Windows host from container for X11
$displayTarget = "host.docker.internal:0.0"

Write-Host "Starting Nuke Container..." -ForegroundColor Green
Write-Host "Project Path: $ProjectPath" -ForegroundColor Cyan
Write-Host "Config Path: $ConfigPath" -ForegroundColor Cyan
Write-Host "Display: $displayTarget" -ForegroundColor Cyan

# Chạy container
docker run --rm -it `
  --network=bridge `
  --hostname=nuke-offline-vm `
  --gpus all `
  --privileged `
  --add-host=host.docker.internal:host-gateway `
  -e DISPLAY="$displayTarget" `
  -e NO_NET=1 `
  -e INSTALL_ON_START=0 `
  -v "${ProjectPath}:/root/Projects" `
  -v "${ConfigPath}:/root/.nuke" `
  nuke-commercial

Write-Host "Nuke container has stopped." -ForegroundColor Yellow
