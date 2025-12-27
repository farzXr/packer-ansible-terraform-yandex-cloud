packer {
  required_plugins {
    yandex = {
      version = ">= 1.1.2"
      source  = "github.com/hashicorp/yandex"
    }
    ansible = {
      version = ">= 1.1.0"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

variable "yc_folder_id" {
  type    = string
  default = env("YC_FOLDER_ID")
}

variable "yc_service_account_key_file" {
  type    = string
  default = env("YC_SERVICE_ACCOUNT_KEY_FILE")
}

variable "yc_zone" {
  type    = string
  default = "ru-central1-a"
}

variable "yc_subnet_id" {
  type    = string
  default = env("YC_SUBNET_ID")
}

variable "source_image_family" {
  type    = string
  default = "ubuntu-2204-lts"
}

variable "image_name" {
  type    = string
  default = "nginx-web-server-{{timestamp}}"
}

# Источник для Yandex Cloud
source "yandex" "nginx" {
  service_account_key_file = var.yc_service_account_key_file
  folder_id           = var.yc_folder_id
  source_image_family = var.source_image_family
  image_name          = var.image_name
  image_family        = "nginx-web-server"
  image_description   = "Ubuntu 22.04 with Nginx and custom homepage"

  # Настройки ВМ для сборки
  use_ipv4_nat        = true
  disk_type           = "network-ssd"
  disk_size_gb        = 15
  platform_id         = "standard-v3"
  zone                = var.yc_zone
  subnet_id           = var.yc_subnet_id

  # Настройки ВМ
  instance_cores      = 2
  instance_mem_gb  = 2
  instance_name       = "packer-build-{{timestamp}}"

  # SSH доступ
  ssh_username        = "ubuntu"

  # Тэги
  labels = {
    service     = "nginx"
    environment = "production"
    managed-by  = "packer"
  }
}

# Построение
build {
  sources = ["source.yandex.nginx"]

  # Копируем кастомные файлы на временную машину
  provisioner "file" {
    source      = "nginx.conf"
    destination = "/tmp/nginx.conf"
  }

  provisioner "file" {
    source      = "index.html"
    destination = "/tmp/index.html"
  }

  # Ansible плейбук
  provisioner "ansible" {
    playbook_file = "../ansible/playbook.yml"
    extra_arguments = [
      "--extra-vars", "ansible_python_interpreter=/usr/bin/python3",
      "-v"
    ]
    user = "ubuntu"
    use_proxy = false
  }

  # Дополнительные shell-провижнеры для YC специфичных настроек
  provisioner "shell" {
    inline = [
      # Устанавливаем cloud-init для правильной работы в YC
      "sudo apt-get install -y cloud-init",

      # Очистка кэша apt
      "sudo apt-get clean",

      # Очистка логов
      "sudo rm -f /var/log/*.log",
      "sudo rm -f /var/log/**/*.log",

      # Очистка временных файлов
      "sudo rm -rf /tmp/*",
      "sudo rm -rf /var/tmp/*",

      # Очистка истории команд
      "cat /dev/null > ~/.bash_history"
    ]
  }

  # Пост-процессор для создания манифеста
  post-processor "manifest" {
    output = "manifest-yc.json"
    strip_path = true
  }
}