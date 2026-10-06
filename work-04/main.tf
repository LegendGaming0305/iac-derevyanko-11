resource "yandex_vpc_network" "net" {
  name = "derevyanko-11-tf-net"
}

resource "yandex_vpc_subnet" "subnet" {
  name = "derevyanko-11-tf-subnet"
  zone = "ru-central1-b"

  network_id     = yandex_vpc_network.net.id
  v4_cidr_blocks = ["10.21.1.0/24"]
}

data "yandex_compute_image" "base" {
  family = "debian-12"
}

resource "yandex_compute_instance" "app" {
  name        = "derevyanko-11-tf-app"
  hostname    = "derevyanko-11-tf-app"
  zone        = "ru-central1-b"
  platform_id = "standard-v3"

  allow_stopping_for_update = true

  resources {
    cores         = 2
    core_fraction = 20
    memory        = 4
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.base.id
      size     = 20
      type     = "network-hdd"
    }
  }

  secondary_disk {
    disk_id = yandex_compute_disk.second_disk.id
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.subnet.id
    nat       = true
  }

  metadata = {
    user-data = templatefile("${path.module}/cloud-init.tpl.yaml", {
      SSH_KEY  = trimspace(file(pathexpand("~/.ssh/id_ed25519.pub")))
      APP_PORT = 8033
      GREETING = "devlab"
    })
  }

  labels = {
    env   = "test"
    owner = "derevyanko-11"
  }
}

resource "yandex_compute_disk" "second_disk" {
  name     = "derevyanko-11-tf-seconde-disk"
  zone     = "ru-central1-b"
  size     = 10
  type     = "network-hdd"
  image_id = data.yandex_compute_image.base.id
}

output "app_ip" {
  description = "публичный адрес машины"
  value       = yandex_compute_instance.app.network_interface.0.nat_ip_address
}
