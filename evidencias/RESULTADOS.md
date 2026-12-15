# Evidencias del despliegue

Fecha local del laboratorio: 14 de diciembre de 2026, Ecuador.

| Resultado | Evidencia |
| --- | --- |
| Terraform aplicado | 8 recursos añadidos, 0 cambios, 0 destrucciones. |
| Verificación posterior | `terraform plan -detailed-exitcode` terminó con 0, sin diferencias. |
| Sitio HTTP | [http://52.162.210.105](http://52.162.210.105), HTTP 200. |
| Arranque automatizado | cloud-init terminó con `status: done`. |
| Servicio web | Apache activo, paquete `2.4.52-1ubuntu4.29`. |
| Acceso entrante | Solo se permite TCP/80 desde Internet. |
| SSH desde Internet | Puerto 22 no abierto en la prueba de conexión. |
| Cuenta | Azure for Students, habilitada, límite de gasto activado. |

Los archivos [http.json](http.json), [apache.json](apache.json) y [nsg.json](nsg.json) contienen resultados obtenidos del servidor y de Azure. Se omiten identificadores personales de la suscripción y cualquier material de autenticación.

La comprobación HTTP se hizo desde PowerShell. El navegador integrado de la sesión bloqueó esa IP HTTP por una restricción del cliente; para visualizarla, copia la dirección a tu navegador habitual. La URL usa HTTP porque la consigna permite únicamente el puerto 80.

Para consultar la VM desde la carpeta original:

```powershell
.\scripts\administrar.ps1 -Accion Estado
```

Para reducir el uso de cómputo cuando no se necesite:

```powershell
.\scripts\administrar.ps1 -Accion Apagar
```

La IP y el disco siguen existiendo cuando se desasigna la VM. La eliminación completa requiere `-Accion Eliminar` y la confirmación interactiva de Terraform.
