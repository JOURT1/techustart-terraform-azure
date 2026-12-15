# Estas pruebas usan un proveedor simulado: no contactan Azure ni crean recursos.
mock_provider "azurerm" {
  mock_data "azurerm_subscription" {
    defaults = {
      state          = "Enabled"
      spending_limit = "On"
      quota_id       = "AzureForStudents_2018-01-01"
    }
  }
}

variables {
  azure_region         = "eastus"
  tamano_vm            = "Standard_B1s"
  subscription_id      = "00000000-0000-0000-0000-000000000001"
  ubuntu_image_version = "22.04.202501010" # Dato simulado, no una imagen verificada en Azure.
  ssh_public_key_path  = "./tests/fixtures/test_key.pub"
}

run "configuracion_segura" {
  command = plan

  assert {
    condition     = azurerm_linux_virtual_machine.web.size == "Standard_B1s" && azurerm_resource_group.techustart.location == "eastus"
    error_message = "Se deben respetar los valores por defecto de la consigna."
  }
  assert {
    condition     = azurerm_linux_virtual_machine.web.disable_password_authentication
    error_message = "La autenticacion por contrasena debe estar deshabilitada."
  }
  assert {
    condition = length([
      for rule in azurerm_network_security_group.web.security_rule : rule
      if rule.direction == "Inbound" && rule.access == "Allow" && rule.protocol == "Tcp" && rule.destination_port_range == "80" && rule.source_address_prefix == "Internet"
      ]) == 1 && length([
      for rule in azurerm_network_security_group.web.security_rule : rule
      if rule.direction == "Inbound" && rule.access == "Allow"
    ]) == 1
    error_message = "Solo se debe permitir TCP/80 entrante desde Internet."
  }
  assert {
    condition = length([
      for rule in azurerm_network_security_group.web.security_rule : rule
      if rule.direction == "Inbound" && rule.access == "Deny" && rule.priority == 200 && rule.destination_port_range == "*" && rule.source_address_prefix == "*"
    ]) == 1
    error_message = "Las otras entradas deben quedar denegadas antes de las reglas predeterminadas de Azure."
  }
  assert {
    condition     = azurerm_public_ip.web.sku == "Standard" && azurerm_public_ip.web.allocation_method == "Static" && !azurerm_subnet.web.default_outbound_access_enabled
    error_message = "Se requiere IP Standard estatica y salida explicita mediante esa IP."
  }
  assert {
    condition     = strcontains(base64decode(azurerm_linux_virtual_machine.web.custom_data), "install -y --no-install-recommends apache2")
    error_message = "custom_data debe instalar Apache automaticamente."
  }
}

run "bloquear_limite_desactivado" {
  command = plan
  override_data {
    target = data.azurerm_subscription.actual
    values = { state = "Enabled", spending_limit = "Off", quota_id = "AzureForStudents_2018-01-01" }
  }
  expect_failures = [azurerm_resource_group.techustart]
}

run "bloquear_pago_por_uso" {
  command = plan
  override_data {
    target = data.azurerm_subscription.actual
    values = { state = "Enabled", spending_limit = "On", quota_id = "PayAsYouGo_2014-09-01" }
  }
  expect_failures = [azurerm_resource_group.techustart]
}

run "bloquear_suscripcion_deshabilitada" {
  command = plan
  override_data {
    target = data.azurerm_subscription.actual
    values = { state = "Disabled", spending_limit = "On", quota_id = "AzureForStudents_2018-01-01" }
  }
  expect_failures = [azurerm_resource_group.techustart]
}

run "bloquear_imagen_latest" {
  command = plan
  variables {
    ubuntu_image_version = "latest"
  }
  expect_failures = [var.ubuntu_image_version]
}
