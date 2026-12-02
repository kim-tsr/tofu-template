locals {
  links = ["vmbr11","vmbr12","vmbr13","vmbr14","vmbr15","vmbr16","vmbr21","vmbr22","vmbr30","vmbr31","vmbr32",]

  mgmt = "vmbr1"

  sonic  = "local:import/sonic-vs-202511.qcow2"
  debian = "local:import/debian-13-nocloud-amd64.qcow2"
  vios = "local:import/vios-adventerprisek9-m.spa.159-3.m9.qcow2"
  vios_l2 = "local:import/vios_l2-adventerprisek9-m.ssa.high_iron_20200929.qcow2"

  nodes = {
    "pe"          = { vm_id = 1001, links = ["vmbr11", "vmbr12"], role = "pe", image = local.vios }
    "ce-1"       = { vm_id = 1005, links = ["vmbr11", "vmbr15", "vmbr13"], role = "ce", image = local.vios }
    "ce-2"       = { vm_id = 1006, links = ["vmbr12", "vmbr16", "vmbr13"], role = "ce", image = local.vios }
    "gw-1"        = { vm_id = 1011, links = ["vmbr15", "vmbr21", "vmbr14"], role = "routeur", image = local.vios }
    "gw-2"        = { vm_id = 1012, links = ["vmbr16", "vmbr22", "vmbr14"], role = "routeur", image = local.vios }
    "access-1"    = { vm_id = 1021, links = ["vmbr21", "vmbr30", "vmbr31"], role = "switch", image = local.vios_l2 }
    "access-2"    = { vm_id = 1022, links = ["vmbr22", "vmbr30", "vmbr32"], role = "switch", image = local.vios_l2 }
    "client-1"    = { vm_id = 1031, links = ["vmbr31"], role = "computer", image = local.debian }
    "client-2"    = { vm_id = 1032, links = ["vmbr32"], role = "computer", image = local.debian }
  }
}

module "node" {
  source         = "../module/vm"

  depends_on = [proxmox_virtual_environment_network_linux_bridge.link]

  for_each       = local.nodes
  name           = each.key
  tags           = ["topologie_2", each.value.role]
  vm_id          = each.value.vm_id
  image_path     = each.value.image
  disk_interface = each.value.image == local.debian ? "scsi0" : "virtio0"
  datastore_id   = "vmdata"

  nics = concat([local.mgmt], each.value.links)
}