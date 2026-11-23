variable "prefix" {
  description = "Префикс ресурсов"
  type        = string
}

variable "zone" {
  description = "Зона доступности"
  type        = string
}

variable "subnet_cidr" {
  description = "Диапазон адресов подсети"
  type        = string
}

variable "app_port" {
  description = "Порт, на котором отвечает приложение"
  type        = number

  validation {
    condition     = var.app_port > 1023 && var.app_port < 65536
    error_message = "Порт должен быть в диапазоне 1024–65535."
  }
}

variable "disk_size" {
  description = "Размер загрузочного диска, ГБ"
  type        = number
  default     = 20
}

variable "disk_type" {
  description = "Тип загрузочного диска"
  type        = string
  default     = "network-hdd"
}

variable "vm_count" {
  description = "Сколько машин в группе"
  type        = number
  default     = 1
}

variable "image_family" {
  description = "Семейство образа"
  type        = string
}

variable "greeting" {
  description = "Слово на странице"
  type        = string
}

variable "env" {
  description = "Имя окружения, ставится меткой"
  type        = string
}


variable "web_password" {
  description = "Пароль к странице приложения"
  type        = string
  sensitive   = true
}

variable "open_ports" {
  description = "Открытые порты приложения"
  type        = list(number)
}

variable "ssh_public_key" {
  description = "Открытая часть ключа SSH для доступа на машины"
  type        = string
}
