terraform {
  required_version = ">= 1.8"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.220.0"
    }
  }
}

provider "yandex" {
  service_account_key_file = pathexpand("~/.yc-keys/derevyanko-11-key.json")

  cloud_id  = "b1ggdlc8gchk1nhrsh2h"
  folder_id = "b1gtoc090kjv1pc44fes"
  zone      = "ru-central1-b"
}
