locals {
  ssh_public_key = file("${path.module}/../../assets/id_svc_automation.pub")
}