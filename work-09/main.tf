data "yandex_vpc_network" "existing" {
  name = "default"
}

resource "yandex_vpc_subnet" "subnet" {
  name           = "${var.prefix}-work-09-subnet"
  zone           = var.zone
  network_id     = data.yandex_vpc_network.existing.id
  v4_cidr_blocks = [var.subnet_cidr]
}

resource "yandex_vpc_security_group" "web" {
  name       = "${var.prefix}-work-09-sg"
  network_id = data.yandex_vpc_network.existing.id

  # 22 — только с адреса администратора: через него Ansible настраивает машины
  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.admin_cidr]
  }

  # Порт сервиса
  ingress {
    protocol       = "TCP"
    port           = var.app_port
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2404-lts"
}

resource "yandex_compute_instance" "web" {
  # checkov:skip=CKV_YC_2: публичный адрес нужен — через него Ansible настраивает
  # машины, а пользователи открывают страницу. Снаружи открыт только порт
  # приложения, 22 — с адреса администратора. Стенд сносится в конце работы.
  for_each    = toset(["web-1", "web-2"])
  name        = "${var.prefix}-work-09-${each.key}"
  hostname    = "${var.prefix}-${each.key}"
  zone        = var.zone
  platform_id = "standard-v3"

  resources {
    cores         = 2
    core_fraction = 20
    memory        = 2
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = 10
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.subnet.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.web.id]
  }

  metadata = {
    user-data = templatefile("${path.module}/cloud-init.tpl.yaml", {
      ssh_key = var.ssh_public_key
    })
  }
}
