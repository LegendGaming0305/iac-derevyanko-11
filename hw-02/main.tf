locals {
  project_id = "5317a85b-1c6c-4056-8394-d97dd843f2ef"
}

resource "cloudru_evolution_vpc_vpc" "net" {
  project_id  = local.project_id
  name        = "derevyanko-11-hw2-net"
  description = "env=test owner=derevyanko-11"
}
resource "cloudru_evolution_compute_subnet" "subnet_a" {
  project_id = local.project_id
  name       = "derevyanko-11-hw2-subnet-a"
  zone       = { name = "ru.AZ-1" }

  vpc_id         = cloudru_evolution_vpc_vpc.net.id
  subnet_address = "10.21.1.0/24"
  routed_network = true
  default        = true
  dns_servers    = { value = ["8.8.8.8"] }
}

resource "cloudru_evolution_compute_subnet" "subnet_b" {
  project_id = local.project_id
  name       = "derevyanko-11-hw2-subnet-b"
  zone       = { name = "ru.AZ-2" }

  vpc_id         = cloudru_evolution_vpc_vpc.net.id
  subnet_address = "10.21.2.0/24"
  routed_network = true
  default        = true
  dns_servers    = { value = ["8.8.8.8"] }
}

resource "cloudru_evolution_compute_security_group" "sg_a" {
  project_id = local.project_id
  name       = "derevyanko-11-hw2-sg-a"
  zone       = { name = cloudru_evolution_compute_subnet.subnet_a.zone.name }
}

resource "cloudru_evolution_compute_security_group" "sg_b" {
  project_id = local.project_id
  name       = "derevyanko-11-hw2-sg-b"
  zone       = { name = cloudru_evolution_compute_subnet.subnet_b.zone.name }
}

resource "cloudru_evolution_compute_security_group_rule" "ssh" {
  count             = 2
  security_group_id = [cloudru_evolution_compute_security_group.sg_a.id, cloudru_evolution_compute_security_group.sg_b.id][count.index]

  direction        = "TRAFFIC_DIRECTION_INGRESS"
  ether_type       = "ETHER_TYPE_IPV4"
  ip_protocol      = "IP_PROTOCOL_TCP"
  port_range       = "22:22"
  remote_ip_prefix = "0.0.0.0/0"
}
resource "cloudru_evolution_compute_security_group_rule" "app" {
  count             = 2
  security_group_id = [cloudru_evolution_compute_security_group.sg_a.id, cloudru_evolution_compute_security_group.sg_b.id][count.index]

  direction        = "TRAFFIC_DIRECTION_INGRESS"
  ether_type       = "ETHER_TYPE_IPV4"
  ip_protocol      = "IP_PROTOCOL_TCP"
  port_range       = "8033:8033"
  remote_ip_prefix = "0.0.0.0/0"
}
resource "cloudru_evolution_compute_security_group_rule" "egress_tcp" {
  count             = 2
  security_group_id = [cloudru_evolution_compute_security_group.sg_a.id, cloudru_evolution_compute_security_group.sg_b.id][count.index]

  direction        = "TRAFFIC_DIRECTION_EGRESS"
  ether_type       = "ETHER_TYPE_IPV4"
  ip_protocol      = "IP_PROTOCOL_TCP"
  port_range       = "1:65535"
  remote_ip_prefix = "0.0.0.0/0"
}
resource "cloudru_evolution_compute_security_group_rule" "egress_udp" {
  count             = 2
  security_group_id = [cloudru_evolution_compute_security_group.sg_a.id, cloudru_evolution_compute_security_group.sg_b.id][count.index]

  direction        = "TRAFFIC_DIRECTION_EGRESS"
  ether_type       = "ETHER_TYPE_IPV4"
  ip_protocol      = "IP_PROTOCOL_UDP"
  port_range       = "1:65535"
  remote_ip_prefix = "0.0.0.0/0"
}

data "cloudru_evolution_compute_image_collection" "all" {
  project_id = local.project_id
  page_size  = 100
}


resource "cloudru_evolution_compute_external_ip" "web" {
  count = 2

  project_id = local.project_id
  name       = "derevyanko-11-hw2-web-${count.index + 1}-ip"
  zone       = { name = count.index % 2 == 0 ? cloudru_evolution_compute_subnet.subnet_a.zone.name : cloudru_evolution_compute_subnet.subnet_b.zone.name }
}

resource "cloudru_evolution_compute_interface" "web" {
  count = 2

  project_id = local.project_id
  name       = "derevyanko-11-hw2-web-${count.index + 1}-nic"
  zone       = { name = count.index % 2 == 0 ? cloudru_evolution_compute_subnet.subnet_a.zone.name : cloudru_evolution_compute_subnet.subnet_b.zone.name }
  subnet     = { id = count.index % 2 == 0 ? cloudru_evolution_compute_subnet.subnet_a.id : cloudru_evolution_compute_subnet.subnet_b.id }

  type                       = "INTERFACE_TYPE_REGULAR"
  interface_security_enabled = true
  security_groups            = [{ id = count.index % 2 == 0 ? cloudru_evolution_compute_security_group.sg_a.id : cloudru_evolution_compute_security_group.sg_b.id }]
  attach_external_ip         = { id = cloudru_evolution_compute_external_ip.web[count.index].id }

  depends_on = [
    cloudru_evolution_compute_security_group_rule.ssh,
    cloudru_evolution_compute_security_group_rule.app,
    cloudru_evolution_compute_security_group_rule.egress_tcp,
    cloudru_evolution_compute_security_group_rule.egress_udp,
  ]
}

resource "cloudru_evolution_compute_disk" "boot" {
  count = 2

  project_id = local.project_id
  name       = "derevyanko-11-hw2-web-${count.index + 1}-boot"
  zone       = { name = count.index % 2 == 0 ? cloudru_evolution_compute_subnet.subnet_a.zone.name : cloudru_evolution_compute_subnet.subnet_b.zone.name }
  size       = 20
  bootable   = true
  disk_type  = { name = "HDD" }

  image = {
    id = [
      for img in data.cloudru_evolution_compute_image_collection.all.images : img.id
      if img.name == "debian-12"
    ][0]
  }
}


resource "cloudru_evolution_compute_vm" "web" {
  count = 2

  project_id  = local.project_id
  name        = "derevyanko-11-hw2-web-${count.index + 1}"
  description = "env=test owner=derevyanko-11"
  zone        = { name = count.index % 2 == 0 ? cloudru_evolution_compute_subnet.subnet_a.zone.name : cloudru_evolution_compute_subnet.subnet_b.zone.name }

  flavor = {
    name = "lowcost10-1-2"
  }

  network_interfaces = [{ id = cloudru_evolution_compute_interface.web[count.index].id }]
  disks              = [{ id = cloudru_evolution_compute_disk.boot[count.index].id }]

  # image_metadata = {
  #   public_key = { string_value = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPmqynRKgk+PqRZoU3zz2uWmGg3mK6ok4thPyOqo00Gn derevyanko-11" }
  # }

  cloud_init_userdata = base64encode(join("\n", [
    "#cloud-config",
    yamlencode(merge(
      yamldecode(templatefile("${path.module}/cloud-init.tpl.yaml", {
        SSH_KEY  = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPmqynRKgk+PqRZoU3zz2uWmGg3mK6ok4thPyOqo00Gn derevyanko-11"
        APP_PORT = 8033
        GREETING = "devlab"
      })),
      {
        hostname          = "derevyanko-11-hw2-web-${count.index + 1}"
        preserve_hostname = false
      }
    )),
  ]))
}

resource "cloudru_evolution_nlb_target_group" "tg" {
  project_id = local.project_id
  name       = "derevyanko-11-hw2-tg"

  target_vms = [
    for i, vm in cloudru_evolution_compute_vm.web : {
      id           = vm.id
      interface_id = cloudru_evolution_compute_interface.web[i].id
    }
  ]
}

resource "cloudru_evolution_nlb_network_load_balancer" "lb" {
  project_id = local.project_id
  name       = "derevyanko-11-hw2-lb"
  vpc_id     = cloudru_evolution_vpc_vpc.net.id

  external_address = { allocate = true }

  availability_zones = [
    {
      name    = cloudru_evolution_compute_subnet.subnet_a.zone.name
      subnets = [{ id = cloudru_evolution_compute_subnet.subnet_a.id }]
    },
    {
      name    = cloudru_evolution_compute_subnet.subnet_b.zone.name
      subnets = [{ id = cloudru_evolution_compute_subnet.subnet_b.id }]
    },
  ]

  rules = [{
    name            = "derevyanko-11-hw2-rule"
    target_group_id = cloudru_evolution_nlb_target_group.tg.id
    algorithm       = "ALG_ROUND_ROBIN"

    listeners = [{
      name        = "derevyanko-11-hw2-listener"
      port        = 80
      target_port = 8033
    }]

    health_check = {
      disabled            = false
      port                = 8033
      timeout             = "5s"
      interval            = "10s"
      healthy_threshold   = 5
      unhealthy_threshold = 5
      http                = { path = "/" }
    }
  }]
}