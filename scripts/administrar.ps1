<#
.SYNOPSIS
Consulta, detiene, inicia o elimina el laboratorio desde esta misma carpeta.
.EXAMPLE
.\scripts\administrar.ps1 -Accion Estado
.EXAMPLE
.\scripts\administrar.ps1 -Accion Apagar
#>
[CmdletBinding()]
param(
    [ValidateSet('Estado', 'Apagar', 'Encender', 'Eliminar')]
    [string]$Accion = 'Estado'
)

$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
$workspaceDir = [System.IO.Path]::GetFullPath((Join-Path $projectDir '..\..'))
$localCliBin = Join-Path $workspaceDir 'work\tools\azure-cli-2.94.1\bin'
$localTerraformBin = Join-Path $workspaceDir 'work\tools\terraform-1.14.9'
$localAzureConfig = Join-Path $workspaceDir 'work\azure-config'
$localTerraformData = Join-Path $workspaceDir 'work\terraform-provider-data'

# Solo configura esta sesion; no modifica el PATH permanente de Windows.
if (Test-Path -LiteralPath (Join-Path $localCliBin 'az.cmd')) {
    $env:PATH = $localCliBin + ';' + $env:PATH
}
if (Test-Path -LiteralPath (Join-Path $localTerraformBin 'terraform.exe')) {
    $env:PATH = $localTerraformBin + ';' + $env:PATH
}
if (Test-Path -LiteralPath $localAzureConfig) { $env:AZURE_CONFIG_DIR = $localAzureConfig }
if (Test-Path -LiteralPath $localTerraformData) { $env:TF_DATA_DIR = $localTerraformData }
$env:CHECKPOINT_DISABLE = '1'

Get-Command az -ErrorAction Stop | Out-Null
Get-Command terraform -ErrorAction Stop | Out-Null
$configPath = Join-Path $projectDir 'terraform.tfvars.json'
if (-not (Test-Path -LiteralPath $configPath)) {
    throw 'Falta terraform.tfvars.json en esta copia. Usa la carpeta original del despliegue o completa la preparacion.'
}
$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
$subscriptionId = $config.subscription_id

Push-Location $projectDir
try {
    switch ($Accion) {
        'Apagar' {
            & az vm deallocate --subscription $subscriptionId --resource-group rg-techustart-dev --name vm-techustart-web --output none --only-show-errors
            if ($LASTEXITCODE -ne 0) { throw 'No se pudo desasignar la VM.' }
            Write-Host 'VM desasignada. La IP y el disco siguen existiendo y pueden consumir credito.'
        }
        'Encender' {
            & az vm start --subscription $subscriptionId --resource-group rg-techustart-dev --name vm-techustart-web --output none --only-show-errors
            if ($LASTEXITCODE -ne 0) { throw 'No se pudo iniciar la VM.' }
            & (Join-Path $PSScriptRoot 'comprobar-web.ps1')
        }
        'Eliminar' {
            Write-Host 'Terraform pedira confirmar la eliminacion completa del laboratorio. Guarda tus evidencias primero.'
            & terraform destroy
            if ($LASTEXITCODE -ne 0) { throw 'La eliminacion no termino correctamente.' }
            return
        }
    }
    & az vm show --subscription $subscriptionId --resource-group rg-techustart-dev --name vm-techustart-web --show-details --query '{estado:powerState,tamano:hardwareProfile.vmSize,ip:publicIps}' --output json --only-show-errors
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar la VM. Si expiro la sesion, ejecuta az login.' }
} finally {
    Pop-Location
}
