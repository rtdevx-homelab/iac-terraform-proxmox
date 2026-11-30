module "srv-swrm-mgr1" {
  source = "../../modules/vm"

  name        = "srv-swrm-mgr1"
  vm_id       = 201
  node_name   = "pve2"
  template_id = 901

  cpu       = 2
  memory    = 4096
  disk_size = 20

  mac_address = "44:1A:90:C3:C8:B3"

}

module "srv-swrm-mgr2" {
  source = "../../modules/vm"

  name        = "srv-swrm-mgr2"
  vm_id       = 202
  node_name   = "pve2"
  template_id = 901


  cpu       = 2
  memory    = 4096
  disk_size = 20

  mac_address = "D8:6D:FD:16:F2:17"

}

module "srv-swrm-mgr3" {
  source = "../../modules/vm"

  name        = "srv-swrm-mgr3"
  vm_id       = 203
  node_name   = "pve2"
  template_id = 901


  cpu       = 2
  memory    = 4096
  disk_size = 20

  mac_address = "2E:7D:64:12:7C:4A"

}

module "srv-swrm-node1" {
  source = "../../modules/vm"

  name        = "srv-swrm-node1"
  vm_id       = 211
  node_name   = "pve2"
  template_id = 901


  cpu       = 2
  memory    = 4096
  disk_size = 20

  mac_address = "4E:60:C3:70:6A:1B"

}

module "srv-swrm-node2" {
  source = "../../modules/vm"

  name        = "srv-swrm-node2"
  vm_id       = 212
  node_name   = "pve2"
  template_id = 901


  cpu       = 2
  memory    = 4096
  disk_size = 20

  mac_address = "C6:A0:52:28:63:30"

}

module "srv-swrm-node3" {
  source = "../../modules/vm"

  name        = "srv-swrm-node3"
  vm_id       = 213
  node_name   = "pve2"
  template_id = 901


  cpu       = 2
  memory    = 4096
  disk_size = 20

  mac_address = "DE:09:35:FD:9A:9D"

}

module "srv-ansible1" {
  source = "../../modules/vm"

  name        = "srv-ansible1"
  vm_id       = 216
  node_name   = "pve2"
  template_id = 901


  cpu = 2
  memory = 4096
  disk_size = 20

  mac_address = "3A:70:C8:AD:C6:13"
 
}

module "srv-ansible2" {
  source = "../../modules/vm"

  name        = "srv-ansible2"
  vm_id       = 217
  node_name   = "pve2"
  template_id = 901


  cpu = 2
  memory = 4096
  disk_size = 20

  mac_address = "EE:9C:5C:BD:E1:F3"
 
}

module "srv-ghactions1" {
  source = "../../modules/vm"

  name        = "srv-ghactions1"
  vm_id       = 221
  node_name   = "pve2"
  template_id = 901


  cpu = 2
  memory = 4096
  disk_size = 20

  mac_address = "2E:A0:EB:95:D3:5F"

}

module "srv-ghactions2" {
  source = "../../modules/vm"

  name        = "srv-ghactions2"
  vm_id       = 222
  node_name   = "pve2"
  template_id = 901


  cpu = 2
  memory = 4096
  disk_size = 20

  mac_address = "AA:1E:86:B1:8A:AF"
  
}

module "srv-test1" {
  source = "../../modules/vm"

  name        = "srv-test1"
  vm_id       = 231
  node_name   = "pve2"
  template_id = 901


  cpu = 2
  memory = 4096
  disk_size = 20

  mac_address = "2E:A0:EB:95:D3:5F"

}

module "srv-test2" {
  source = "../../modules/vm"

  name        = "srv-test2"
  vm_id       = 232
  node_name   = "pve2"
  template_id = 901


  cpu = 2
  memory = 4096
  disk_size = 20

  mac_address = "26:6F:D1:C2:74:C1"

}

module "srv-test3" {
  source = "../../modules/vm"

  name        = "srv-test3"
  vm_id       = 233
  node_name   = "pve2"
  template_id = 901


  cpu = 2
  memory = 4096
  disk_size = 20

  mac_address = "2E:0F:EE:86:4F:B2"

}