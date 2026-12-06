variable "prefix" {
  description = "Личный префикс ресурсов"
  type        = string
}

variable "zone" {
  description = "Фактическая рабочая зона из П6"
  type        = string
}

variable "subnet_cidr" {
  description = "Подсеть A своего варианта"
  type        = string
}

variable "app_port" {
  description = "Персональный порт приложения"
  type        = number
  validation {
    condition     = var.app_port > 1023 && var.app_port < 65536
    error_message = "Нужен порт 1024–65535."
  }
}

variable "ssh_public_key" {
  description = "Открытый SSH-ключ управляющего компьютера"
  type        = string
}

variable "admin_cidr" {
  description = "Адрес, с которого разрешён SSH, в виде x.x.x.x/32"
  type        = string
  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && endswith(var.admin_cidr, "/32")
    error_message = "Нужен один адрес: x.x.x.x/32."
  }
}
