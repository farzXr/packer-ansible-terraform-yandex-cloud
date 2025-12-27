terraform {
  required_version = ">= 1.0"
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.92.0"
    }
  }
}

provider "yandex" {
  service_account_key_file = var.yc_service_account_key_file
  folder_id = var.yc_folder_id
  zone      = "ru-central1-a"
}