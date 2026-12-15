[CmdletBinding()]
param(
    [ValidateRange(10, 1800)]
    [int]$TimeoutSeconds = 600
)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    $url = & terraform output -raw url_web
    if ($LASTEXITCODE -ne 0 -or -not $url) { throw 'No se encontro url_web. Completa terraform apply primero.' }
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    Write-Host "Comprobando $url mientras termina cloud-init..."
    do {
        try {
            $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10
            if ($response.StatusCode -eq 200 -and $response.Content -match 'TechUStart') {
                Write-Host "OK: HTTP 200 y pagina TechUStart disponibles en $url"
                return
            }
        } catch {
            Write-Verbose $_.Exception.Message
        }
        Start-Sleep -Seconds 5
    } while ((Get-Date) -lt $deadline)
    throw 'La web no paso la comprobacion a tiempo. Revisa cloud-init, Apache, el NSG y la salida a Internet mediante Run Command.'
} finally {
    Pop-Location
}
