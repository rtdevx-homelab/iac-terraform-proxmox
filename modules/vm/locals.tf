# INFO: Local configurations

# INFO: SSH key for automation service account (svc-automation)

locals {
  ssh_public_key = file("${path.module}/../../assets/id_svc_automation.pub")
}