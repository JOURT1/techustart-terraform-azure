variable "azure_region" {
  description = "Region de Azure para los recursos del laboratorio."
  type        = string
  default     = "eastus"
}

variable "tamano_vm" {
  description = "Tamano de la VM. B1s es economico; su gratuidad depende de la oferta."
  type        = string
  default     = "Standard_B1s"
}

variable "subscription_id" {
  description = "ID de la suscripcion Azure for Students, con limite de gasto activado."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id debe ser un UUID valido de Azure."
  }
}

variable "ssh_public_key_path" {
  description = "Ruta de la clave PUBLICA SSH. La clave privada nunca se entrega a Terraform."
  type        = string
  default     = "./keys/techustart.pub"
}

variable "ubuntu_image_version" {
  description = "Version numerica FIJA de Ubuntu 22.04 LTS Gen2; consultar y elegir una en Azure."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.ubuntu_image_version))
    error_message = "Usa una version numerica explicita (Major.Minor.Build); latest no esta permitido."
  }
}
