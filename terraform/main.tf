variable "yc_folder_id" {
  type        = string
  description = "Yandex Cloud Folder ID"
}

variable "yc_service_account_key_file" {
  type        = string
  description = "Yandex Cloud Folder ID"
}

variable "yc_cloud_id" {
  type        = string
  description = "Yandex Cloud ID"
}

variable "image_id" {
  type        = string
  description = "Image ID from Packer build"
  default     = ""
}

# Чтение ID образа из манифеста Packer
data "local_file" "packer_manifest" {
  filename = "${path.module}/../packer/manifest-yc.json"
}

locals {
  # Извлекаем ID образа из манифеста Packer
  manifest_data = try(jsondecode(data.local_file.packer_manifest.content), {})
  image_id_from_manifest = try(local.manifest_data.builds[0].artifact_id, null)

  # Используем явный image_id или из манифеста
  final_image_id = coalesce(var.image_id, local.image_id_from_manifest)
}

# Сеть
data "yandex_vpc_network" "web_network" {
  name        = "default"
}

resource "yandex_vpc_subnet" "web_subnet" {
  name           = "web-subnet"
  zone           = "ru-central1-a"
  network_id     = data.yandex_vpc_network.web_network.id
  v4_cidr_blocks = ["192.168.10.0/24"]
}

# Security Group
resource "yandex_vpc_security_group" "web_sg" {
  name        = "web-security-group"
  description = "Security group for web servers"
  network_id  = data.yandex_vpc_network.web_network.id

  ingress {
    protocol       = "TCP"
    description    = "HTTP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 80
  }

  ingress {
    protocol       = "TCP"
    description    = "HTTPS"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 443
  }

  ingress {
    protocol       = "TCP"
    description    = "SSH"
    v4_cidr_blocks = ["0.0.0.0/0"] # Ограничьте в продакшене!
    port           = 22
  }

  egress {
    protocol       = "ANY"
    description    = "Outbound traffic"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }
}

# Compute Instance
resource "yandex_compute_instance" "web_server" {
  name        = "web-server"
  platform_id = "standard-v3"
  zone        = "ru-central1-a"

  resources {
    cores  = 2
    memory = 2
  }

  boot_disk {
    initialize_params {
      image_id = local.final_image_id
      size     = 15
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.web_subnet.id
    nat       = true
    security_group_ids = [yandex_vpc_security_group.web_sg.id]
  }

  metadata = {
    ssh-keys = "ubuntu:${file("~/.ssh/root_id_rsa.pub")}" # Укажите путь к вашему SSH ключу
    user-data = "#cloud-config\nruncmd:\n  - echo 'Instance launched from Packer image: ${local.final_image_id}' > /tmp/launch.log"
  }

  scheduling_policy {
    preemptible = true # Для экономии средств (не для production!)
  }

  labels = {
    service     = "nginx"
    environment = "production"
    managed-by  = "terraform"
  }
}

# Load Balancer (опционально)
resource "yandex_lb_network_load_balancer" "web_lb" {
  name = "web-load-balancer"

  listener {
    name = "http-listener"
    port = 80
    external_address_spec {
      ip_version = "ipv4"
    }
  }

  attached_target_group {
    target_group_id = yandex_lb_target_group.web_tg.id

    healthcheck {
      name = "http-healthcheck"
      http_options {
        port = 80
        path = "/health"
      }
    }
  }
}

resource "yandex_lb_target_group" "web_tg" {
  name = "web-target-group"

  target {
    subnet_id = yandex_vpc_subnet.web_subnet.id
    address   = yandex_compute_instance.web_server.network_interface.0.ip_address
  }
}

# Outputs
output "web_server_public_ip" {
  value       = yandex_compute_instance.web_server.network_interface.0.nat_ip_address
  description = "Public IP address of the web server"
}

output "web_server_internal_ip" {
  value       = yandex_compute_instance.web_server.network_interface.0.ip_address
  description = "Internal IP address of the web server"
}