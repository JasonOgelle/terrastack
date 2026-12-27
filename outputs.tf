output "website_url" {
  description = "URL for accessing the NGINX web server"
  value       = "http://localhost:${var.external_port}"
}

output "container_name" {
  description = "Name of the deployed Docker container"
  value       = docker_container.web.name
}

output "network_name" {
  description = "Name of the Docker network"
  value       = docker_network.terrastack_network.name
}