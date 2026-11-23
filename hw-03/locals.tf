locals {
  stand = "${var.prefix}-${var.env}-tf"

  common_labels = {
    env   = var.env
    owner = var.prefix
  }
}
