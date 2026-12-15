# TechUStart: VM Linux con Apache en Azure

Entrega de Terraform para un laboratorio académico. Incluye infraestructura, protección de acceso, instalación automática de Apache, bloqueo de versiones, pruebas locales y eliminación de los recursos.

**Servidor desplegado y comprobado:** [http://52.162.210.105](http://52.162.210.105), respuesta HTTP 200, Apache activo y cloud-init finalizado. Terraform 1.14.9 y AzureRM 4.81.0 crearon los ocho recursos del laboratorio.

**Repositorio público:** [JOURT1/techustart-terraform-azure](https://github.com/JOURT1/techustart-terraform-azure).

## Laboratorio que ya está funcionando

| Dato | Valor real |
| --- | --- |
| VM | `vm-techustart-web`, en ejecución. |
| Región | `northcentralus`, permitida por la suscripción. |
| Tamaño | `Standard_B2ats_v2`, x64, 2 vCPU y 1 GiB de RAM. |
| Disco | 30 GiB, HDD Standard `Standard_LRS`. |
| Ubuntu | Canonical 22.04 LTS Gen2, versión fija `22.04.202612120`. |
| Red | Una IP pública Standard estática; entrada HTTP/80, SSH/22 cerrado. |
| Cuenta | Azure for Students, límite de gasto `On`; saldo inicial verificado de USD 100. |
| Evidencias | [Resultados reales](evidencias/RESULTADOS.md), [verificación](VERIFICACION.md). |

La política de esta cuenta no permite `eastus` y Azure restringe B1s en la región alternativa consultada. Por eso el perfil real usa `northcentralus` y B2ats v2. Las variables conservan exactamente los valores por defecto de la consigna. B2ats v2 figura entre las VM con 750 horas mensuales gratuitas durante los primeros 12 meses para clientes elegibles; los discos y la IP pueden consumir crédito aparte. [Oferta oficial](https://azure.microsoft.com/en-us/free/students).

Desde la carpeta original puedes consultar y administrar la VM:

```powershell
.\scripts\administrar.ps1 -Accion Estado
.\scripts\comprobar-web.ps1
```

El servidor se dejó encendido por petición del usuario. Para desasignarlo cuando no lo necesites, usa `-Accion Apagar`; para volver a servir la web, `-Accion Encender`. La IP y el disco se conservan y pueden seguir consumiendo crédito. `-Accion Eliminar` ejecuta `terraform destroy` con confirmación interactiva.

La carpeta original contiene el estado y la configuración personal necesarios para administrar esta VM. El repositorio público y el ZIP entregan código, guía y evidencias; excluyen esos archivos privados. Las secciones de preparación y despliegue que siguen sirven como referencia para recrear el laboratorio, no como una indicación de crear otra VM en una carpeta nueva.

La web se verificó mediante HTTP desde PowerShell. Si el navegador integrado bloquea la IP HTTP, copia la URL a un navegador habitual. No se configuró HTTPS porque la consigna abre únicamente TCP/80.

## 1. Primero: cómo evitar un cargo a tu tarjeta

La oferta **Azure for Students** publica USD 100 de crédito utilizables durante 12 meses y no requiere tarjeta al registrarse. Al agotarse el crédito, la suscripción se deshabilita. Esta solución está preparada para esa oferta, conservando su límite de gasto.

Eso permite realizar el deber con crédito promocional, sujeto a sus condiciones. **No significa que todos los recursos cuesten USD 0:** la VM, el disco y la IP pública pueden consumir ese crédito. `Standard_B1s` es un tamaño económico; no demuestra por sí mismo que tu cuenta tenga una asignación gratuita aplicable.

Antes de desplegar:

1. Entra a [Azure Portal](https://portal.azure.com/) y abre **Suscripciones**. Selecciona la suscripción que realmente corresponde a **Azure for Students**. El nombre visible puede cambiarse y no es una prueba de la oferta.
2. Comprueba que sigue habilitada, que el crédito está vigente y que tiene saldo disponible. Consulta el portal de [Azure Sponsorships](https://www.microsoftazuresponsorships.com/) si tu oferta presenta allí el saldo.
3. Conserva el **límite de gasto activado**. No selecciones opciones para quitarlo, actualizar a pago por uso o contratar planes adicionales.
4. Si el proceso te exige tarjeta, si aparece `Pay-As-You-Go` o si no puedes comprobar la protección, detente. Este proyecto bloquea esas suscripciones en vez de cambiarles el tipo.
5. Despliega solo el tiempo necesario para obtener tus evidencias y elimina todo al terminar.

El código consulta `state`, `spending_limit` y `quota_id` en Azure. Exige `Enabled`, `On` y una oferta `AzureForStudents`. Las comprobaciones también están en Terraform, para que omitir el script de preparación no omita esa protección.

Estos controles no son un contrato de facturación ni cambian tu suscripción. El límite tiene excepciones para ciertos servicios externos; este proyecto no contrata esos servicios ni utiliza imágenes con planes adicionales. Tampoco detecta cargos de otros recursos que ya tengas en otras suscripciones. Un presupuesto o una alerta no sustituye un límite de gasto.

Si la cuenta te la dio un bootcamp, confirma la oferta real: una cuenta educativa no siempre equivale a Azure for Students. **Azure for Students Starter es otra oferta y no es la apropiada para esta VM.** No necesitas abrir cuentas duplicadas: la oferta estudiantil se limita a una suscripción por cliente elegible. Si no eres elegible, pide a tu institución un laboratorio con presupuesto controlado; mientras tanto puedes entregar y probar este código sin desplegar.

Referencias: [condiciones de Azure for Students](https://azure.microsoft.com/en-us/pricing/offers/ms-azr-0170p/), [límite de gasto](https://learn.microsoft.com/en-us/azure/cost-management-billing/manage/spending-limit), [reactivación y consulta de crédito](https://learn.microsoft.com/en-us/azure/cost-management-billing/manage/azurestudents-subscription-disabled).

## 2. Archivos que debes entregar

| Archivo | Función |
| --- | --- |
| `variables.tf` | Variables exigidas y datos propios de tu suscripción, clave e imagen. |
| `main.tf` | Todos los bloques de infraestructura, en el orden solicitado. |
| `.terraform.lock.hcl` | AzureRM 4.81.0 y checksums oficiales del proveedor. |
| `.terraform-version` | Registra Terraform CLI 1.14.9 para herramientas compatibles. |
| `terraform.tfvars.example` | Plantilla sin datos de tu cuenta; no se carga automáticamente. |
| `scripts/preparar.ps1` | Comprueba la suscripción, imagen y tamaño; genera configuración local. |
| `scripts/comprobar-web.ps1` | Espera una respuesta HTTP válida que contenga TechUStart. |
| `scripts/administrar.ps1` | Consulta, apaga, enciende o elimina la VM desde la carpeta original. |
| `despliegue-real.tfvars.example` | Perfil de la región, tamaño e imagen que sí se desplegaron. |
| `evidencias/` | Resultados reales de HTTP, Apache y NSG, sin credenciales. |
| `tests/seguridad.tftest.hcl` | Cinco pruebas con Azure simulado, sin recursos reales. |
| `tests/fixtures/test_key.pub` | Clave pública de prueba; no utilizarla para tu VM real. |
| `.gitignore` | Excluye estado, claves, planes y configuración personal de Git. |
| `VERIFICACION.md` | Resultado y límites de las verificaciones realizadas. |
| `Guia-TechUStart.pdf` | Versión imprimible de esta guía. Copia los comandos desde el README para conservar sus líneas. |

El ZIP de entrega no contiene claves privadas, estado de Terraform, tokens, planes guardados ni binarios del proveedor. Mantén `.terraform.lock.hcl` al copiar o subir el proyecto; algunos exploradores ocultan archivos cuyo nombre empieza por punto.

## 3. Arquitectura y decisiones

```mermaid
flowchart LR
    U[Navegador] -->|HTTP TCP 80| P[IP pública Standard]
    P --> S[NSG: permite 80 y deniega el resto]
    S --> N[NIC en subred 10.20.1.0/24]
    N --> V[Ubuntu 22.04 LTS + Apache]
```

Se crean ocho recursos: un grupo de recursos, una red virtual, una subred, una IP pública, un NSG, una NIC, una asociación NIC-NSG y una VM. El disco de sistema se configura dentro de la VM. La consulta de suscripción es de solo lectura.

| Elemento | Configuración |
| --- | --- |
| Grupo | `rg-techustart-dev`, dedicado exclusivamente al deber. |
| Región | `var.azure_region`, por defecto `eastus`. |
| Red virtual | `10.20.0.0/16`. |
| Subred | `10.20.1.0/24`. |
| IP pública | Standard, IPv4, estática; permite entrada HTTP y salida explícita. |
| NSG | Prioridad 100: permite Internet a TCP/80. Prioridad 200: deniega las otras entradas. |
| VM | `var.tamano_vm`, por defecto `Standard_B1s`. |
| Imagen | Canonical Ubuntu 22.04 LTS Gen2, con versión numérica fija. |
| Disco | 30 GiB, `Standard_LRS`; capacidad facturada según los tramos de Azure. |
| Usuario | `azureuser`, clave pública RSA, acceso por contraseña deshabilitado. |
| Web | Apache instalado automáticamente durante el primer arranque. |

**Importante sobre SSH:** configurar una clave de acceso no abre el puerto 22. El deber permite únicamente el puerto 80 entrante, así que SSH desde Internet quedará bloqueado. Para diagnóstico puedes usar Run Command de Azure con los permisos correspondientes, sin abrir otro puerto.

La segunda regla del NSG evita que la regla predeterminada de Azure `AllowVNetInBound` permita otros puertos desde la red virtual. El NSG se asocia realmente a la NIC y la VM espera a que esa asociación exista. Solo declarar un NSG, sin asociarlo, no protegería la VM.

La salida predeterminada de la subred está deshabilitada. La IP pública de la NIC proporciona la salida explícita necesaria para consultar los repositorios de Ubuntu. No se agrega un NAT Gateway. Las reglas de salida predeterminadas del NSG permiten instalar paquetes y comunicarse con Azure; las respuestas a esas conexiones salientes se permiten por el seguimiento de estado del NSG.

La VM declara una identidad administrada `SystemAssigned`, que Azure asignó durante el aprovisionamiento. Se conserva explícitamente en Terraform para evitar que un plan posterior intente retirarla. Este proyecto no le asigna roles adicionales.

HTTP satisface la consigna, pero no cifra el tráfico. Utiliza esta web como demostración pública sin contraseñas, formularios ni datos personales. Un sistema de producción requeriría TLS y otras decisiones que quedan fuera de este deber.

Referencias: [reglas de NSG](https://learn.microsoft.com/en-us/azure/virtual-network/network-security-groups-overview), [salida de red explícita](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access).

## 4. Qué impide actualizaciones inesperadas

El proyecto combina varias medidas:

1. `version = "~> 4.0"` admite AzureRM desde 4.0.0 hasta antes de 5.0.0. Cumple la consigna y evita pasar automáticamente a la siguiente versión mayor. **No fija por sí solo una versión exacta.**
2. `.terraform.lock.hcl` fija **AzureRM 4.81.0**, con hashes oficiales. Se incluyeron comprobaciones para Windows amd64 y Linux amd64.
3. Ejecuta `terraform init -lockfile=readonly`. Así no se reescribe el archivo de bloqueo. No uses `terraform init -upgrade` durante el deber.
4. Se probó con **Terraform 1.14.9**. `required_version = "~> 1.14.0"` limita la CLI a la serie 1.14; `.terraform-version` documenta el parche usado. Ese archivo no instala ni fija la CLI por sí mismo.
5. La imagen requiere una versión numérica elegida por ti. La validación rechaza `latest`. Una vez guardada, la misma versión se reutiliza hasta que tú la cambies.
6. El script de arranque está dentro de `main.tf`. No ejecuta un instalador remoto mediante `curl | bash`.

**Alcance real:** `apt-get update` descarga el catálogo actual de Ubuntu y `apt-get install apache2` obtiene la versión disponible en esos repositorios. El enunciado exige precisamente ese comportamiento. El bloqueo del proveedor no bloquea paquetes de Ubuntu y tampoco congela posibles actualizaciones de seguridad del sistema operativo. Los reintentos y la espera por el bloqueo de `dpkg` ayudan ante fallos transitorios; no garantizan disponibilidad de Internet.

No se puede prometer que un script funcionará para siempre: Azure puede retirar imágenes, modificar servicios o limitar capacidad. Para reproducibilidad estricta de todos los paquetes habría que usar repositorios con snapshots controlados o una imagen propia previamente construida y probada, con un proceso deliberado de actualizaciones de seguridad. Esa opción requiere mantenimiento y puede agregar almacenamiento; no se agrega al laboratorio.

Referencias: [restricciones de versión](https://developer.hashicorp.com/terraform/language/expressions/version-constraints), [archivo de bloqueo](https://developer.hashicorp.com/terraform/language/files/dependency-lock).

## 5. Preparación en Windows y PowerShell

Descomprime el ZIP y abre PowerShell en la carpeta `TechUStart-Terraform-Azure`. Conserva esa misma carpeta hasta eliminar los recursos: allí quedará el estado necesario para que Terraform sepa qué creó.

### 5.1. Herramientas

Necesitas Terraform 1.14.9, Azure CLI y OpenSSH Client (`ssh-keygen`). Terraform y Azure CLI son herramientas gratuitas; los recursos de nube se rigen por tu suscripción.

- Descarga la CLI exacta de [Terraform 1.14.9](https://releases.hashicorp.com/terraform/1.14.9/), extrae `terraform.exe` y agrega su carpeta al PATH. Comprueba el archivo con el SHA256SUMS publicado en esa página. No necesitas una cuenta de Terraform Cloud.
- Instala [Azure CLI para Windows](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli-windows) si falta. Por ejemplo, con WinGet: `winget install --exact --id Microsoft.AzureCLI`.
- OpenSSH Client está disponible como característica opcional de Windows. Instálala si `ssh-keygen` no existe.

Abre otra terminal si modificaste el PATH y comprueba:

```powershell
terraform version
az version
Get-Command ssh-keygen
```

No necesitas crear un service principal, pegar una contraseña ni escribir un secreto de Azure en los archivos.

### 5.2. Iniciar sesión y comprobar la oferta

```powershell
az login
az account list --query "[].{Nombre:name,ID:id,Estado:state}" --output table
$subscriptionId = Read-Host 'Pega el ID de tu suscripcion Azure for Students'
az account set --subscription $subscriptionId
$subscriptionUri = "https://management.azure.com/subscriptions/${subscriptionId}?api-version=2022-12-01"
az rest --method get --url $subscriptionUri --query "{Estado:state,Oferta:subscriptionPolicies.quotaId,Limite:subscriptionPolicies.spendingLimit}" --output json
```

Continúa únicamente si la oferta es Azure for Students, el estado es `Enabled`, el límite es `On` y comprobaste saldo vigente en el portal. `Off` y `CurrentPeriodOff` no son aceptables para este laboratorio.

### 5.3. Registrar los proveedores de recursos, si hace falta

Estos son servicios internos de Azure y no son el plugin `azurerm` de Terraform. Registrarlos no crea una VM ni contrata un plan adicional. El registro automático del plugin está deshabilitado para evitar registrar servicios ajenos al deber.

```powershell
az provider show --namespace Microsoft.Compute --query registrationState --output tsv
az provider show --namespace Microsoft.Network --query registrationState --output tsv
```

Si alguno no está `Registered`, registra únicamente ese proveedor:

```powershell
az provider register --namespace Microsoft.Compute --wait
az provider register --namespace Microsoft.Network --wait
```

Los discos administrados pertenecen a Microsoft.Compute. Este proyecto no crea una cuenta de Storage. Si tu usuario no puede registrar proveedores, pide al administrador que registre esos dos; no necesitas dar permisos adicionales indiscriminadamente.

### 5.4. Consultar y elegir una imagen exacta

La lista puede tardar porque consulta Azure. Elige una versión numérica disponible en tu región; este comando solo muestra candidatos y no crea recursos:

```powershell
$imagenes = az vm image list --location eastus --publisher Canonical --offer 0001-com-ubuntu-server-jammy --sku 22_04-lts-gen2 --all --subscription $subscriptionId --output json | ConvertFrom-Json
$imagenes | Sort-Object { [version]$_.version } -Descending | Select-Object -First 5 version,urn | Format-Table -AutoSize
$imageVersion = Read-Host 'Copia una version numerica de la tabla'
```

No copies el número del archivo de pruebas: es un dato simulado. Si cambias de región, reemplaza `eastus` aquí y usa el mismo valor en el script del siguiente paso. No se incluye un número inventado como imagen predeterminada.

### 5.5. Preparar los valores y la clave SSH

```powershell
.\scripts\preparar.ps1 -SubscriptionId $subscriptionId -UbuntuImageVersion $imageVersion
```

El script comprueba la suscripción, los proveedores registrados, la existencia de la imagen y restricciones regionales del tamaño. Rechaza una imagen que tenga un plan adicional. La disponibilidad y la cuota final de CPU se confirman al desplegar; comprobar un SKU no reserva capacidad.

Genera una clave RSA de 3072 bits en `keys/techustart`, solicitando una passphrase, y escribe la clave pública en `keys/techustart.pub`. Guarda la passphrase de forma privada. Terraform solo lee el archivo `.pub`; no guarda tu clave privada en el estado. No compartas la carpeta `keys` con tu profesor ni la subas a Git.

Después genera `terraform.tfvars.json`, que Terraform carga automáticamente. Incluye la suscripción, región, tamaño, versión fija de Ubuntu y ruta pública. El script no sobrescribe una configuración existente ni cambia la imagen automáticamente.

Si una política local de PowerShell bloquea el script, puedes revisar su contenido y ejecutar `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass` solo para esa terminal, siempre que las políticas de tu institución lo permitan. Como alternativa, sigue la plantilla `terraform.tfvars.example`, genera tu clave con `ssh-keygen -t rsa -b 3072 -f ./keys/techustart` y configura los valores manualmente. No mantengas simultáneamente `terraform.tfvars` y `terraform.tfvars.json` con datos distintos.

## 6. Validar, revisar y desplegar

### 6.1. Validación gratuita sin recursos de Azure

```powershell
terraform init -backend=false -lockfile=readonly
terraform fmt -check -recursive
terraform validate
terraform test
```

`init` descarga el proveedor, pero no crea recursos facturables. `validate` revisa el código. `terraform test` utiliza explícitamente un proveedor simulado; sus cinco pruebas no requieren cuenta de Azure. Puedes ejecutar esta sección sin completar la preparación ni tener una suscripción. El simulador aporta los valores y la clave pública de prueba.

### 6.2. Plan real: revisar antes de crear

Una vez completada la preparación con tu cuenta:

```powershell
terraform plan -out=techustart.tfplan
```

En una suscripción y carpeta nuevas, se esperan **8 recursos por crear, 0 por cambiar y 0 por destruir**. Revisa los nombres, la región, `Standard_B1s`, `Standard_LRS`, la imagen, la clave pública y el NSG. El plan consulta Azure y comprueba el límite, pero no es una cotización ni confirma que cada componente esté cubierto por una cuota gratuita.

Comprueba el consumo estimado de la VM Linux B1s, un disco HDD Standard de 30 GiB, una IP pública Standard IPv4 y el tráfico saliente en la [calculadora oficial](https://azure.microsoft.com/en-us/pricing/calculator/). Las tarifas dependen de región, oferta y fecha. No se afirma una factura de cero. Como referencia, la tarifa pública regular de B2ats v2 Linux en northcentralus consultada fue USD 0.0094/h antes de beneficios, aproximadamente USD 6.86 por 730 horas; disco, IP y tráfico se calculan aparte. Las horas incluidas en la oferta pueden cubrir el cómputo, según elegibilidad y uso. [Tarifas públicas de Azure](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices).

No reutilices un plan antiguo si cambiaste las condiciones de la cuenta. Un plan guardado contiene el resultado de las lecturas hechas al generarlo; vuelve a ejecutar `plan` después de cualquier cambio de oferta o límite.

### 6.3. Crear la infraestructura

Este es el paso que realmente crea recursos y empieza a consumir crédito. Hazlo solo después de las comprobaciones anteriores:

```powershell
terraform apply techustart.tfplan
terraform output ip_publica
terraform output -raw url_web
```

Aplicar un plan guardado ejecuta ese plan directamente, sin una segunda pregunta interactiva de Terraform. Por eso se separa la revisión del paso de creación. No se usa `-auto-approve`.

Terraform puede terminar antes de que `cloud-init` finalice. La salida tendrá esta forma, con tu IP real:

```text
ip_publica = "<IP_REAL_ASIGNADA_POR_AZURE>"
url_web    = "http://<IP_REAL_ASIGNADA_POR_AZURE>"
```

No se fijan credenciales de Azure en el código. Si el proveedor informa que falta una suscripción, confirma que se generó `terraform.tfvars.json` y que `az login` corresponde al directorio correcto.

## 7. Verificar Apache y obtener evidencias

Ejecuta el verificador desde la raíz del proyecto:

```powershell
.\scripts\comprobar-web.ps1
```

Espera hasta diez minutos con intervalos de cinco segundos. Solo declara éxito cuando recibe HTTP 200 y la página contiene `TechUStart`. También puedes abrir manualmente la URL de `terraform output -raw url_web` en el navegador. Escribe `http://` explícitamente; no se configuró HTTPS.

Para comprobar que SSH no está expuesto:

```powershell
$publicIp = terraform output -raw ip_publica
Test-NetConnection -ComputerName $publicIp -Port 22 -InformationLevel Quiet
```

El resultado esperado es `False`. El NSG contiene la regla de denegación que lo impide; una prueba de conexión aislada no reemplaza revisar esa configuración.

Si la web no responde, usa **VM > Run command > RunShellScript** o Azure CLI:

```powershell
az vm run-command invoke --subscription $subscriptionId --resource-group rg-techustart-dev --name vm-techustart-web --command-id RunShellScript --scripts 'cloud-init status --wait; systemctl is-active apache2; tail -n 60 /var/log/techustart-bootstrap.log' --query value --output json
```

Revisa también `/var/log/cloud-init-output.log` si el script no comenzó. Un estado `error` de cloud-init o un servicio `failed` significa que la instalación debe diagnosticarse, aunque `terraform apply` haya terminado. Run Command utiliza el agente de Azure y la autorización de tu cuenta; no necesita abrir el puerto 22. Requiere permisos y conectividad saliente del agente.

Evidencias recomendadas para entregar:

1. `terraform validate` y las cinco pruebas exitosas.
2. Plan con ocho altas y sin destrucciones previas.
3. Salida `ip_publica` y navegador mostrando “TechUStart funciona”.
4. Reglas del NSG y su asociación a la NIC.
5. Resultado de la limpieza final.

Oculta datos personales de facturación, identificadores que no quieras publicar y cualquier secreto. No fabriques capturas de un despliegue que no hiciste.

Referencia: [Run Command en Linux](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/run-command).

## 8. Limpiar al terminar para dejar de consumir crédito

Guarda tus capturas y elimina los recursos desde la misma carpeta y con el mismo estado:

```powershell
terraform plan -destroy -out=limpieza.tfplan
terraform apply limpieza.tfplan
az group exists --name rg-techustart-dev --subscription $subscriptionId
```

El último resultado debe ser `false`. El disco configurado dentro de la VM se elimina con ella mediante el comportamiento predeterminado del proveedor y, finalmente, Terraform elimina el grupo dedicado. Revisa el portal si hubo errores o si se crearon recursos manualmente durante la práctica.

El plan de destrucción debe mostrar únicamente recursos del deber. Si ese grupo ya existía con datos de otra actividad, no lo uses para este proyecto. No agregues archivos o recursos ajenos al grupo dedicado.

**Apagar Linux desde dentro puede seguir facturando cómputo.** Desasignar la VM detiene ese cómputo, pero el disco y la IP pueden seguir consumiendo crédito. Para cerrar el deber, destruye el conjunto. La facturación puede reflejar consumos anteriores con retraso; comprueba también otras suscripciones o grupos que ya tuvieras.

Si perdiste el estado, no vuelvas a aplicar a ciegas. Comprueba en el portal que `rg-techustart-dev` sea exclusivamente de este laboratorio y elimínalo allí. Si la suscripción quedó deshabilitada y no permite limpiar, consulta a soporte; no la conviertas a pago por uso para completar el deber.

Referencia: [estados y facturación de VM](https://learn.microsoft.com/en-us/azure/virtual-machines/states-billing).

## 9. Explicación para defender el deber

- **Variables:** `azure_region` y `tamano_vm` son cadenas con los valores exactos solicitados. Las variables adicionales evitan incrustar datos personales y una imagen cambiante.
- **Terraform y proveedor:** el bloque `terraform` controla compatibilidad; `azurerm` se configura con `features {}`. El lock conserva la versión probada.
- **Grupo de recursos:** reúne el laboratorio y facilita su eliminación. Sus precondiciones bloquean una suscripción que no cumple la protección prevista.
- **Red:** VNet y subred crean el espacio privado; la NIC conecta la VM y la IP pública permite HTTP y salida explícita.
- **Seguridad:** el NSG permite solo TCP/80 entrante y rechaza el resto; se asocia a la NIC antes de crear la VM. La autenticación usa una clave pública y deshabilita contraseñas.
- **Ubuntu:** se utiliza una imagen LTS de Canonical, con versión concreta en vez de `latest`.
- **Apache:** `custom_data` recibe `base64encode(...)`. Azure entrega ese contenido a cloud-init; Bash se ejecuta como root, por eso no necesita `sudo`. `apt-get update` seguido de `apt-get install ... apache2` cumple la instalación pedida.
- **Comprobación:** `apache2ctl configtest` revisa la configuración y `systemctl enable --now apache2` inicia el servicio y lo habilita para próximos arranques. El archivo de registro facilita el diagnóstico.
- **Output:** `azurerm_public_ip.web.ip_address` imprime la dirección real asignada por Azure; se agrega una salida con la URL HTTP.
- **Límite de la solución:** las versiones de Terraform y del proveedor están controladas; la disponibilidad de Azure y los paquetes descargados por APT siguen siendo dependencias externas.

## 10. Errores frecuentes

| Mensaje o síntoma | Qué revisar |
| --- | --- |
| `BLOQUEADO` por límite u oferta | Detente y comprueba la suscripción. No borres la protección para forzar un despliegue de pago. |
| `RequestDisallowedByAzure` o por política | Tu oferta o institución puede restringir regiones. Revisa ubicaciones permitidas; cambia `azure_region` deliberadamente y consulta la imagen allí. |
| `SkuNotAvailable` o cuota de CPU | No se garantiza capacidad B1s. Revisa región y cuota. No selecciones automáticamente un tamaño mayor ni cambies a pago por uso. |
| `PlatformImageNotFound` | Consulta imágenes en la misma región y registra otra versión explícita. Revisa si cambiarla reemplazará la VM. |
| `MissingSubscriptionRegistration` | Registra Microsoft.Compute y Microsoft.Network con un usuario autorizado. |
| Falta `keys/techustart.pub` | Ejecuta la preparación o genera tu propia clave. No uses la fixture de las pruebas para una VM. |
| Error en `init -lockfile=readonly` | Conserva el lock original. Usa Terraform 1.14.9 y una plataforma cubierta; no elimines el lock ni ejecutes `-upgrade` como primera solución. |
| HTTP tarda o falla | Espera a cloud-init y revisa los registros, Apache, la asociación del NSG y salida a repositorios. |
| Navegador intenta HTTPS | Usa la URL `http://` del output. Solo TCP/80 está abierto. |
| Cambió `custom_data` o la imagen | Esos cambios pueden reemplazar la VM. Revisa siempre el plan. |

Las instrucciones y fuentes se consultaron el 14 de diciembre de 2026. La oferta, el saldo inicial, el límite, los permisos y la capacidad se comprobaron en la cuenta utilizada; el consumo posterior debe consultarse en Azure y puede reflejarse con retraso.
