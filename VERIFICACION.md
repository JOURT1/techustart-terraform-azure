# Verificación de la entrega y del servidor real

Despliegue realizado el **14 de diciembre de 2026, hora de Ecuador**. La comprobación HTTP se registró el 15 de diciembre a las 01:25 UTC.

**Servidor:** [http://52.162.210.105](http://52.162.210.105)

| Comprobación | Resultado real |
| --- | --- |
| Oferta de la suscripción | `AzureForStudents_2018-01-01`. |
| Estado y límite de gasto | `Enabled`, `On`. |
| Terraform | CLI 1.14.9 y AzureRM 4.81.0, proveedor oficial firmado. |
| Plan y aplicación | 8 recursos añadidos, 0 modificados, 0 destruidos. |
| Plan posterior al despliegue | Código de salida 0: infraestructura y configuración coinciden, sin cambios pendientes. |
| VM | `VM running`, `Standard_B2ats_v2`, `northcentralus`. |
| Imagen | Canonical Ubuntu 22.04 LTS Gen2, `22.04.202612120`. |
| Disco | `Standard_LRS`, 30 GiB. |
| cloud-init | `status: done`. |
| Apache | Servicio `active`; paquete `2.4.52-1ubuntu4.29`. |
| HTTP | 200; título `TechUStart / Laboratorio DevOps`. |
| NSG | Permite Internet a TCP/80 y deniega las demás entradas. |
| Puerto 22 | Conexión rechazada o agotada; no se observó abierto. |
| Pruebas de Terraform | 5 pruebas con proveedor simulado correctas. |
| Preparación PowerShell simulada | 8 casos correctos: configuración válida y siete rechazos preventivos. |
| Sintaxis | Bash y scripts PowerShell válidos. |

Las evidencias originales de HTTP, Apache y NSG están en [evidencias](evidencias/RESULTADOS.md). El navegador integrado rechazó la apertura de la IP HTTP con una restricción del cliente. La respuesta HTTP se comprobó directamente desde PowerShell y el estado del servidor mediante el agente de Azure; no se afirma una comprobación visual de la web en ese navegador.

Se conservan `eastus` y `Standard_B1s` como valores por defecto en `variables.tf`, exactamente como exige la consigna. El perfil real usa una región permitida y un tamaño que Azure sí admite en esta cuenta. No se cambió la oferta a pago por uso.

El estado de Terraform, la configuración personal, la clave privada y la sesión de Azure permanecen en la carpeta de trabajo local y están excluidos del repositorio público y del ZIP. La VM sigue encendida por petición del usuario; el crédito puede disminuir por el disco, la IP y cualquier uso no cubierto por las cantidades gratuitas. El bloqueo de versiones de Terraform no congela los paquetes instalados mediante APT ni la disponibilidad futura de imágenes de Azure.
