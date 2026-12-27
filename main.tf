terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.7.0"
    }
  }
}

provider "docker" {}

# Create a dedicated Docker network
resource "docker_network" "terrastack_network" {
  name   = "terrastack-network"
  driver = "bridge"
}

# Download the NGINX image
resource "docker_image" "nginx" {
  name         = "nginx:stable-alpine"
  keep_locally = true
}

# Create the web server container
resource "docker_container" "web" {
  name  = "terrastack-web"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.terrastack_network.name
  }

  ports {
    internal = 80
    external = var.external_port
    ip       = "127.0.0.1"
  }
}