param(
    [int]$Puerto = 5256,
    [switch]$AbrirFirewall,
    [switch]$Publico
)

$ErrorActionPreference = "Stop"

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  NexaSoft Taller Automotriz - Modo Compartido" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

if ($AbrirFirewall) {
    $ruleName = "NexaSoft TallerAutomotriz API ($Puerto)"
    $existing = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
    if (-not $existing) {
        Write-Host "Creando regla de Firewall de Windows para el puerto $Puerto..." -ForegroundColor Yellow
        New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort $Puerto -Action Allow | Out-Null
        Write-Host "Regla de firewall creada correctamente." -ForegroundColor Green
    } else {
        Write-Host "La regla de firewall '$ruleName' ya existe." -ForegroundColor Green
    }
}

$ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object {
        $_.IPAddress -ne "127.0.0.1" -and
        $_.IPAddress -notlike "169.254.*" -and
        $_.PrefixOrigin -ne "WellKnown"
    } |
    Select-Object -ExpandProperty IPAddress -Unique

Write-Host ""
Write-Host "Links para compartir en tu misma red Wi-Fi / LAN:" -ForegroundColor Green
Write-Host "  Local: http://localhost:$Puerto"
foreach ($ip in $ips) {
    Write-Host "  Red:   http://${ip}:$Puerto" -ForegroundColor Yellow
}
Write-Host ""
Write-Host "Nota: Si otra PC en tu Wi-Fi no conecta, ejecuta PowerShell como Administrador y corre:" -ForegroundColor DarkGray
Write-Host "  .\iniciar-web-compartida.ps1 -AbrirFirewall" -ForegroundColor DarkGray
Write-Host ""

$env:ASPNETCORE_URLS = "http://0.0.0.0:$Puerto"

if ($Publico) {
    $cloudflared = Get-Command cloudflared -ErrorAction SilentlyContinue
    $ngrok = Get-Command ngrok -ErrorAction SilentlyContinue

    if ($cloudflared) {
        Write-Host "Iniciando API y tunel publico HTTPS con Cloudflare Tunnel..." -ForegroundColor Cyan
        $apiProc = Start-Process -FilePath "dotnet" -ArgumentList "run --project src\TallerAutomotriz.API --no-launch-profile" -PassThru -NoNewWindow
        try {
            Start-Sleep -Seconds 3
            & cloudflared tunnel --url "http://localhost:$Puerto"
        } finally {
            if ($apiProc -and -not $apiProc.HasExited) {
                Stop-Process -Id $apiProc.Id -Force -ErrorAction SilentlyContinue
            }
        }
        exit 0
    } elseif ($ngrok) {
        Write-Host "Iniciando API y tunel publico HTTPS con ngrok..." -ForegroundColor Cyan
        $apiProc = Start-Process -FilePath "dotnet" -ArgumentList "run --project src\TallerAutomotriz.API --no-launch-profile" -PassThru -NoNewWindow
        try {
            Start-Sleep -Seconds 3
            & ngrok http $Puerto
        } finally {
            if ($apiProc -and -not $apiProc.HasExited) {
                Stop-Process -Id $apiProc.Id -Force -ErrorAction SilentlyContinue
            }
        }
        exit 0
    } else {
        Write-Host "Para compartir un link publico por Internet (fuera de tu Wi-Fi), instala Cloudflare Tunnel (gratis, sin cuenta):" -ForegroundColor Yellow
        Write-Host "  winget install --id Cloudflare.cloudflared -e" -ForegroundColor White
        Write-Host "Luego cierra y abre PowerShell y vuelve a ejecutar:" -ForegroundColor Yellow
        Write-Host "  .\iniciar-web-compartida.ps1 -Publico" -ForegroundColor White
        Write-Host ""
        Write-Host "Iniciando solo en modo red local (LAN)..." -ForegroundColor Cyan
    }
}

dotnet run --project src\TallerAutomotriz.API --no-launch-profile
