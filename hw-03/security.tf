resource "yandex_vpc_security_group" "sg" {
  name       = "${local.stand}-sg"
  network_id = data.yandex_vpc_network.net.id
  labels     = local.common_labels

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  dynamic "ingress" {
    for_each = var.open_ports
    content {
      protocol       = "TCP"
      port           = ingress.value
      v4_cidr_blocks = ["0.0.0.0/0"]
    }
  }

}