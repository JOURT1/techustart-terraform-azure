<#
.SYNOPSIS
Valida Azure for Students, limite de gasto, imagen y SKU; genera tfvars locales.
No crea recursos en Azure y no ejecuta terraform apply.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[0-9a-fA-F-]{36}$')]
    [string]$SubscriptionId,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+$')]
    [string]$UbuntuImageVersion,

    [string]$Region = 'eastus',
    [string]$VmSize = 'Standard_B1s'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$projectDir = Split-Path -Parent $PSScriptRoot
$tfvarsPath = Join-Path $projectDir 'terraform.tfvars.json'

function Invoke-AzureJson {
    param([string[]]$Arguments)
    $raw = & az @Arguments --only-show-errors --output json
    if ($LASTEXITCODE -ne 0) { throw 'Fallo Azure CLI. Revisa az login, permisos y los argumentos.' }
    if (-not $raw) { throw 'Azure CLI no devolvio datos.' }
    return ($raw | ConvertFrom-Json)
}

Get-Command az -ErrorAction Stop | Out-Null
Get-Command ssh-keygen -ErrorAction Stop | Out-Null
if ((Test-Path -LiteralPath $tfvarsPath) -or (Test-Path -LiteralPath (Join-Path $projectDir 'terraform.tfvars'))) {
    throw 'Ya existe terraform.tfvars o terraform.tfvars.json. Revisalo; no se sobrescribira ni cambiara la imagen automaticamente.'
}

$subscriptionUri = "https://management.azure.com/subscriptions/${SubscriptionId}?api-version=2022-12-01"
$subscription = Invoke-AzureJson -Arguments @('rest', '--method', 'get', '--url', $subscriptionUri)
if ($subscription.state -ne 'Enabled') { throw 'La suscripcion no esta habilitada.' }
if ($subscription.subscriptionPolicies.spendingLimit -ne 'On') {
    throw 'BLOQUEADO: el limite de gasto no esta On. No retires el limite ni actives pago por uso.'
}
if ($subscription.subscriptionPolicies.quotaId -notmatch '^AzureForStudents(_|$)') {
    throw 'BLOQUEADO: la oferta no es Azure for Students. El nombre visible de una suscripcion no prueba su oferta.'
}
Write-Host 'Azure for Students: oferta, estado y limite de gasto verificados.'
Write-Host 'Revisa tambien en el portal que tengas credito disponible y vigente.'

$groupExists = Invoke-AzureJson -Arguments @('group', 'exists', '--name', 'rg-techustart-dev', '--subscription', $SubscriptionId)
if ($groupExists) {
    throw 'El grupo rg-techustart-dev ya existe. No se reutilizara un grupo que pudiera contener recursos ajenos al deber.'
}

foreach ($namespace in @('Microsoft.Compute', 'Microsoft.Network')) {
    $provider = Invoke-AzureJson -Arguments @('provider', 'show', '--namespace', $namespace, '--subscription', $SubscriptionId)
    if ($provider.registrationState -ne 'Registered') {
        throw "Registra primero $namespace con: az provider register --namespace $namespace --subscription $SubscriptionId --wait"
    }
}

$urn = "Canonical:0001-com-ubuntu-server-jammy:22_04-lts-gen2:${UbuntuImageVersion}"
$image = Invoke-AzureJson -Arguments @('vm', 'image', 'show', '--location', $Region, '--urn', $urn, '--subscription', $SubscriptionId)
if ($image.PSObject.Properties['plan'] -and $null -ne $image.plan) {
    throw 'La imagen tiene un plan Marketplace adicional. No se utilizara en este laboratorio.'
}
$skus = @(Invoke-AzureJson -Arguments @('vm', 'list-skus', '--location', $Region, '--size', $VmSize, '--resource-type', 'virtualMachines', '--all', '--subscription', $SubscriptionId))
$usableSkus = @($skus | Where-Object {
    $_.name -eq $VmSize -and @($_.restrictions | Where-Object { $_.type -eq 'Location' }).Count -eq 0
})
if ($usableSkus.Count -eq 0) {
    throw "El tamano $VmSize no esta disponible para la suscripcion en $Region. No se cambiara automaticamente a uno mas caro."
}

$keysDir = Join-Path $projectDir 'keys'
New-Item -ItemType Directory -Path $keysDir -Force | Out-Null
$privateKeyPath = Join-Path $keysDir 'techustart'
$publicKeyPath = "$privateKeyPath.pub"
if (-not (Test-Path -LiteralPath $publicKeyPath)) {
    if (Test-Path -LiteralPath $privateKeyPath) { throw 'Existe la clave privada sin archivo .pub. Recupera su clave publica antes de continuar.' }
    Write-Host 'Generando clave RSA de 3072 bits. Introduce una passphrase y guardala de forma privada.'
    & ssh-keygen -t rsa -b 3072 -f $privateKeyPath -C 'techustart-lab'
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo generar la clave SSH.' }
}
$publicKey = [System.IO.File]::ReadAllText($publicKeyPath).Trim()
if ($publicKey -notmatch '^ssh-rsa\s+[A-Za-z0-9+/=]+(?:\s|$)') { throw 'Se esperaba una clave publica RSA OpenSSH.' }

$config = [ordered]@{
    subscription_id      = $SubscriptionId
    azure_region         = $Region
    tamano_vm            = $VmSize
    ubuntu_image_version = $UbuntuImageVersion
    ssh_public_key_path  = './keys/techustart.pub'
}
$utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($tfvarsPath, ($config | ConvertTo-Json), $utf8WithoutBom)
Write-Host "Preparacion completa: $tfvarsPath"
Write-Host "Imagen fijada: $urn"
Write-Host 'No se ha creado ningun recurso. Sigue con terraform init -lockfile=readonly y terraform plan.'
