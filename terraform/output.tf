output "load_balancer_ip" {
  value = try(
    [for listener in yandex_lb_network_load_balancer.web_lb.listener :
      listener.external_address_spec[0].address
    ][0],
    "Not configured"
  )
  description = "Load balancer IP address"
}

output "web_url" {
  value       = "http://${yandex_compute_instance.web_server.network_interface.0.nat_ip_address}"
  description = "URL to access the web server"
}

output "used_image_id" {
  value       = local.final_image_id
  description = "Image ID used for deployment"
}