# =========================================================
# AntiGravity Agent AI Server — Windows EC2 Setup Script
# Run this script in PowerShell (as Administrator) on EC2
# =========================================================

$ErrorActionPreference = "Stop"

# ── Configuration ──────────────────────────────────────────
$SERVER_DIR = "C:\antigravity-server"
$NODE_VERSION = "20.19.0"
$NODE_MSI_URL = "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-x64.msi"
$PORT = 3000

# ── Set your API key here ─────────────────────────────────
$env:DASHSCOPE_API_KEY = "YOUR_DASHSCOPE_API_KEY_HERE"

Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "  AntiGravity Server - EC2 Setup Script" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""

# ── Step 1: Install Node.js ──────────────────────────────
Write-Host "[1/6] Checking Node.js..." -ForegroundColor Yellow

$nodeInstalled = $false
try {
    $nodeVersion = node --version 2>$null
    if ($nodeVersion) {
        Write-Host "  Node.js already installed: $nodeVersion" -ForegroundColor Green
        $nodeInstalled = $true
    }
} catch {}

if (-not $nodeInstalled) {
    Write-Host "  Downloading Node.js v$NODE_VERSION..." -ForegroundColor Yellow
    $msiPath = "$env:TEMP\node-v$NODE_VERSION-x64.msi"
    Invoke-WebRequest -Uri $NODE_MSI_URL -OutFile $msiPath -UseBasicParsing
    
    Write-Host "  Installing Node.js (this may take a minute)..." -ForegroundColor Yellow
    Start-Process msiexec -ArgumentList "/i `"$msiPath`" /qn /norestart" -Wait -NoNewWindow
    
    # Refresh PATH
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
    
    $nodeVersion = node --version
    Write-Host "  Node.js installed: $nodeVersion" -ForegroundColor Green
}

$npmVersion = npm --version
Write-Host "  npm version: $npmVersion" -ForegroundColor Green

# ── Step 2: Create server directory ──────────────────────
Write-Host "`n[2/6] Setting up server directory..." -ForegroundColor Yellow

if (-not (Test-Path $SERVER_DIR)) {
    New-Item -ItemType Directory -Path $SERVER_DIR -Force | Out-Null
}
Write-Host "  Server directory: $SERVER_DIR" -ForegroundColor Green

# ── Step 3: Copy server files ────────────────────────────
Write-Host "`n[3/6] Server files should be placed in $SERVER_DIR" -ForegroundColor Yellow
Write-Host "  Copy all files from server/ folder to $SERVER_DIR" -ForegroundColor Yellow

# Check if package.json exists (files already copied)
if (Test-Path "$SERVER_DIR\package.json") {
    Write-Host "  Server files found!" -ForegroundColor Green
    
    # Install dependencies
    Write-Host "  Running npm install..." -ForegroundColor Yellow
    Push-Location $SERVER_DIR
    npm install 2>&1 | Out-Host
    Pop-Location
    Write-Host "  Dependencies installed!" -ForegroundColor Green
} else {
    Write-Host "  WARNING: No server files found in $SERVER_DIR" -ForegroundColor Red
    Write-Host "  Please copy the server/ folder contents to $SERVER_DIR first!" -ForegroundColor Red
    Write-Host "  Then run this script again." -ForegroundColor Red
    exit 1
}

# ── Step 4: Set Environment Variables ────────────────────
Write-Host "`n[4/6] Setting environment variables..." -ForegroundColor Yellow

# Set system-wide environment variables (persist across reboots)
[System.Environment]::SetEnvironmentVariable("PORT", "$PORT", "Machine")
[System.Environment]::SetEnvironmentVariable("DASHSCOPE_API_KEY", $env:DASHSCOPE_API_KEY, "Machine")

# Also set for current session
$env:PORT = "$PORT"

Write-Host "  PORT=$PORT" -ForegroundColor Green
Write-Host "  DASHSCOPE_API_KEY=set" -ForegroundColor Green

# ── Step 5: Open Windows Firewall ────────────────────────
Write-Host "`n[5/6] Configuring Windows Firewall..." -ForegroundColor Yellow

# Remove existing rule if any
netsh advfirewall firewall delete rule name="AntiGravity Server" 2>$null | Out-Null

# Add new rule
netsh advfirewall firewall add rule name="AntiGravity Server" `
    dir=in action=allow protocol=TCP localport=$PORT | Out-Null

Write-Host "  Firewall rule added: Allow TCP port $PORT inbound" -ForegroundColor Green

# ── Step 6: Create auto-start task & start server ────────
Write-Host "`n[6/6] Setting up auto-start and starting server..." -ForegroundColor Yellow

# Create a batch file to start the server
$startScript = @"
@echo off
cd /d $SERVER_DIR
set PORT=$PORT
set DASHSCOPE_API_KEY=$($env:DASHSCOPE_API_KEY)
node server.js
"@
Set-Content -Path "$SERVER_DIR\start_server.bat" -Value $startScript

# Create scheduled task for auto-start on boot
$taskName = "AntiGravityServer"
schtasks /delete /tn $taskName /f 2>$null | Out-Null
schtasks /create /tn $taskName `
    /tr "cmd /c `"$SERVER_DIR\start_server.bat`"" `
    /sc onstart /ru SYSTEM /rl HIGHEST /f | Out-Null

Write-Host "  Auto-start task created: $taskName" -ForegroundColor Green

# Start the server now
Write-Host ""
Write-Host "=============================================" -ForegroundColor Green
Write-Host "  Starting AntiGravity Server..." -ForegroundColor Green
Write-Host "  HTTP:  http://0.0.0.0:$PORT" -ForegroundColor Green
Write-Host "  Public: http://18.143.182.63:$PORT" -ForegroundColor Green
Write-Host "=============================================" -ForegroundColor Green
Write-Host ""

Push-Location $SERVER_DIR
node server.js
