output "lb_url" {
  value = "http://${cloudru_evolution_nlb_network_load_balancer.lb.external_address.ipv4}"
}
