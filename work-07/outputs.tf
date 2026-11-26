output "public_ips" {
  description = "Адреса для hosts.yml"
  value = {
    for name, instance in yandex_compute_instance.web :
    name => instance.network_interface[0].nat_ip_address
  }
}
