# INFO: Manages a Proxmox VE cluster backup job.

# INFO: Backup Docker Swarm Nodes

resource "proxmox_backup_job" "daily_backup_swarm" {
  id             = "daily-backup-swarm"
  schedule       = "*-*-* 01:30"
  comment        = "Managed by Terraform"
  storage        = "nfs-pve"
  pool           = proxmox_virtual_environment_pool.terraform_swarm.id
  mode           = "snapshot"
  compress       = "zstd"
  notes_template = "{{guestname}}, {{vmid}}"

  prune_backups = {
    "keep-last"    = "3"
    "keep-weekly"  = "2"
    "keep-monthly" = "1"
  }
}

# INFO: Backup Ansible Nodes

resource "proxmox_backup_job" "daily_backup_ansible" {
  id             = "daily-backup-ansible"
  schedule       = "*-*-* 02:30"
  comment        = "Managed by Terraform"
  storage        = "nfs-pve"
  pool           = proxmox_virtual_environment_pool.terraform_ansible.id
  mode           = "snapshot"
  compress       = "zstd"
  notes_template = "{{guestname}}, {{vmid}}"

  prune_backups = {
    "keep-last"    = "3"
    "keep-weekly"  = "2"
    "keep-monthly" = "1"
  }
}

# INFO: Backup GitHub Actions Nodes

resource "proxmox_backup_job" "daily_backup_ghactions" {
  id             = "daily-backup-ghactions"
  schedule       = "*-*-* 03:30"
  comment        = "Managed by Terraform"
  storage        = "nfs-pve"
  pool           = proxmox_virtual_environment_pool.terraform_ghactions.id
  mode           = "snapshot"
  compress       = "zstd"
  notes_template = "{{guestname}}, {{vmid}}"

  prune_backups = {
    "keep-last"    = "3"
    "keep-weekly"  = "2"
    "keep-monthly" = "1"
  }
}