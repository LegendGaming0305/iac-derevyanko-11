resource "yandex_vpc_network" "net" {
  name = "derevyanko-11-hw2-net"
}

resource "yandex_vpc_subnet" "subnet_a" {
  name = "derevyanko-11-hw2-subnet-a"
  zone = "ru-central1-b"

  network_id     = yandex_vpc_network.net.id
  v4_cidr_blocks = ["10.21.1.0/24"]
}
resource "yandex_vpc_subnet" "subnet_b" {
  name = "derevyanko-11-hw2-subnet-b"
  zone = "ru-central1-d"

  network_id     = yandex_vpc_network.net.id
  v4_cidr_blocks = ["10.21.2.0/24"]
}

data "yandex_compute_image" "base" {
  family = "debian-12"
}

resource "yandex_compute_instance" "web" {
  count       = 2
  platform_id = "standard-v3"

  name     = "derevyanko-11-hw2-web-${count.index + 1}"
  hostname = "derevyanko-11-hw2-web-${count.index + 1}"

  zone                      = count.index % 2 == 0 ? yandex_vpc_subnet.subnet_a.zone : yandex_vpc_subnet.subnet_b.zone
  allow_stopping_for_update = true

  network_interface {
    subnet_id = count.index % 2 == 0 ? yandex_vpc_subnet.subnet_a.id : yandex_vpc_subnet.subnet_b.id
    nat       = true
  }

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
      image_id = data.yandex_compute_image.base.id
      size     = 20
      type     = "network-hdd"
    }
  }

  metadata = {
    user-data = templatefile("${path.module}/cloud-init.tpl.yaml", {
      SSH_KEY  = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPmqynRKgk+PqRZoU3zz2uWmGg3mK6ok4thPyOqo00Gn derevyanko-11"
      APP_PORT = 8033
      GREETING = "devlab"
    })
  }

  labels = {
    env   = "test"
    owner = "derevyanko-11"
  }
}

resource "yandex_lb_target_group" "tg" {
  name      = "derevyanko-11-hw2-tg"
  region_id = "ru-central1"

  dynamic "target" {
    for_each = yandex_compute_instance.web
    content {
      subnet_id = target.value.network_interface.0.subnet_id
        address   = target.value.network_interface.0.ip_address
    }
  }
}

resource "yandex_lb_network_load_balancer" "lb" {
  name = "derevyanko-11-hw2-lb"

  listener {
    name        = "derevyanko-11-hw2-listener"
    port        = 80
    target_port = 8033 # Порт по которому будет идти балансировщик, иначе используется 80 (значение из port)
    external_address_spec {
      ip_version = "ipv4"
    }
  }

  attached_target_group {
    target_group_id = yandex_lb_target_group.tg.id

    healthcheck {
      name = "http"
      http_options {
        port = 8033
        path = "/"
      }
    }
  }
}

output "lb_url" {
  value = "http://${one(flatten(
    [
      for i in yandex_lb_network_load_balancer.lb.listener : [
        for spec in i.external_address_spec : spec.address
      ]
    ]
  ))}"
}
