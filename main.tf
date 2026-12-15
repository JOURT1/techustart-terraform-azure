# 1. Configuracion: ~> 4.0 permite >= 4.0.0 y < 5.0.0.
# .terraform.lock.hcl conserva la version exacta y sus checksums.
terraform {
  required_version = "~> 1.14.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# 2. Proveedor: autenticacion mediante az login; sin secretos en el codigo.
provider "azurerm" {
  features {}

  subscription_id                 = var.subscription_id
  resource_provider_registrations = "none"
}

# Consulta de solo lectura para comprobar la suscripcion antes de crear recursos.
data "azurerm_subscription" "actual" {
  subscription_id = var.subscription_id
}

# 3. Grupo de recursos exclusivo para este deber.
resource "azurerm_resource_group" "techustart" {
  name     = "rg-techustart-dev"
  location = var.azure_region

  tags = {
    proyecto = "TechUStart"
    entorno  = "desarrollo"
    uso      = "deber-academico"
  }

  lifecycle {
    precondition {
      condition     = data.azurerm_subscription.actual.state == "Enabled"
      error_message = "La suscripcion no esta habilitada. No se crearan recursos."
    }
    precondition {
      condition     = lower(data.azurerm_subscription.actual.spending_limit) == "on"
      error_message = "BLOQUEADO: el limite de gasto debe estar On. No lo retires ni migres a pago por uso."
    }
    precondition {
      condition     = can(regex("(?i)^AzureForStudents(_|$)", data.azurerm_subscription.actual.quota_id))
      error_message = "BLOQUEADO: este laboratorio requiere la oferta Azure for Students, no Pay-As-You-Go ni Students Starter."
    }
  }
}

# 4. Red basica: red virtual, subred e IP publica Standard estatica.
resource "azurerm_virtual_network" "techustart" {
  name                = "vnet-techustart-dev"
  location            = azurerm_resource_group.techustart.location
  resource_group_name = azurerm_resource_group.techustart.name
  address_space       = ["10.20.0.0/16"]
  tags                = azurerm_resource_group.techustart.tags
}

resource "azurerm_subnet" "web" {
  name                            = "snet-web"
  resource_group_name             = azurerm_resource_group.techustart.name
  virtual_network_name            = azurerm_virtual_network.techustart.name
  address_prefixes                = ["10.20.1.0/24"]
  default_outbound_access_enabled = false
}

resource "azurerm_public_ip" "web" {
  name                = "pip-techustart-web"
  location            = azurerm_resource_group.techustart.location
  resource_group_name = azurerm_resource_group.techustart.name
  allocation_method   = "Static"
  sku                 = "Standard"
  ip_version          = "IPv4"
  tags                = azurerm_resource_group.techustart.tags
}

# 5. NSG: solo TCP/80 entrante desde Internet. Ninguna regla abre SSH.
resource "azurerm_network_security_group" "web" {
  name                = "nsg-techustart-web"
  location            = azurerm_resource_group.techustart.location
  resource_group_name = azurerm_resource_group.techustart.name
  tags                = azurerm_resource_group.techustart.tags

  security_rule {
    name                       = "Permitir-HTTP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  # Anula tambien AllowVNetInBound, que Azure incorpora de forma predeterminada.
  security_rule {
    name                       = "Denegar-Otras-Entradas"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 6. NIC: conecta subred, IP publica y grupo de seguridad.
resource "azurerm_network_interface" "web" {
  name                = "nic-techustart-web"
  location            = azurerm_resource_group.techustart.location
  resource_group_name = azurerm_resource_group.techustart.name
  tags                = azurerm_resource_group.techustart.tags

  ip_configuration {
    name                          = "ipconfig-web"
    subnet_id                     = azurerm_subnet.web.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.web.id
  }
}

resource "azurerm_network_interface_security_group_association" "web" {
  network_interface_id      = azurerm_network_interface.web.id
  network_security_group_id = azurerm_network_security_group.web.id
}

# 7. VM Linux con clave SSH publica y contrasenas deshabilitadas.
resource "azurerm_linux_virtual_machine" "web" {
  name                            = "vm-techustart-web"
  resource_group_name             = azurerm_resource_group.techustart.name
  location                        = azurerm_resource_group.techustart.location
  size                            = var.tamano_vm
  admin_username                  = "azureuser"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.web.id]
  tags                            = azurerm_resource_group.techustart.tags

  admin_ssh_key {
    username   = "azureuser"
    public_key = file(pathexpand(var.ssh_public_key_path))
  }

  # Azure asigno esta identidad durante el aprovisionamiento. Se declara
  # explicitamente para conservarla y evitar cambios repetidos en el plan.
  # Este proyecto no le concede roles ni permisos adicionales.
  identity {
    type = "SystemAssigned"
  }

  os_disk {
    name                 = "osdisk-techustart-web"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = var.ubuntu_image_version
  }

  # 8. cloud-init ejecuta Bash como root durante el primer arranque.
  # apt-get es la interfaz apropiada para scripts; no necesita sudo como root.
  # Equivale al requisito: sudo apt update && sudo apt install apache2 -y.
  custom_data = base64encode(<<-BASH
    #!/bin/bash
    set -Eeuo pipefail
    exec > >(tee -a /var/log/techustart-bootstrap.log) 2>&1
    export DEBIAN_FRONTEND=noninteractive

    apt-get -o Acquire::Retries=5 -o APT::Update::Error-Mode=any update
    apt-get -o Acquire::Retries=5 -o DPkg::Lock::Timeout=300 install -y --no-install-recommends apache2

    cat > /var/www/html/index.html <<'HTML'
    <!doctype html>
    <html lang="es">
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <title>TechUStart | Laboratorio DevOps</title>
    <style>
      body{font:18px system-ui;background:#eef3f8;color:#142b45;margin:0;padding:8vw}
      main{max-width:760px;background:white;padding:3rem;border-radius:18px}
      small{color:#146b70} h1{font-size:2.8rem;margin:.6rem 0}
    </style>
    <main>
      <small>LABORATORIO ACADEMICO / AZURE + TERRAFORM</small>
      <h1>TechUStart funciona</h1>
      <p>Ubuntu Server y Apache se configuraron automaticamente con cloud-init.</p>
      <p>Acceso web por HTTP, puerto TCP 80.</p>
    </main>
    </html>
    HTML

    apache2ctl configtest
    systemctl enable --now apache2
    systemctl is-active --quiet apache2
    printf 'TechUStart: Apache instalado y activo.\n'
  BASH
  )

  # La proteccion de red debe existir ANTES de encender la VM.
  depends_on = [azurerm_network_interface_security_group_association.web]
}

# 9. Salidas solicitadas: IP publica y direccion web lista para copiar.
output "ip_publica" {
  description = "Direccion IPv4 publica asignada a la VM."
  value       = azurerm_public_ip.web.ip_address
}

output "url_web" {
  description = "URL HTTP; Apache puede tardar unos minutos despues de terraform apply."
  value       = "http://${azurerm_public_ip.web.ip_address}"
}
