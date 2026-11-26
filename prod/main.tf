locals {
  # Un bridge Linux par lien (non VLAN-aware : les VM posent les tags 802.1Q)
  links = [
    "vmbr11", "vmbr12", "vmbr13",           # Opérateur : pe <-> ce-1, pe <-> ce-2, ce-1 <-> ce-2
    "vmbr15", "vmbr16",                     # ce-1 -> dmz-1, ce-2 -> dmz-2
    "vmbr17", "vmbr18", "vmbr19",           # dmz-1 -> fw-1, dmz-2 -> fw-2, dmz-1 <-> dmz-2
    "vmbr14",                               # Lien HA fw-1 <-> fw-2 (pfsync + XMLRPC)
    "vmbr21", "vmbr22", "vmbr30",           # fw-1 -> access-1, fw-2 -> access-2, access-1 <-> access-2
    "vmbr31", "vmbr32",                     # access-1 -> client-1, access-2 -> client-2
  ]

  mgmt = "vmbr1"

  debian   = "local:import/debian-13-nocloud-amd64.qcow2"
  vios     = "local:import/vios-adventerprisek9-m.spa.159-3.m9.qcow2"
  vios_l2  = "local:import/vios_l2-adventerprisek9-m.ssa.high_iron_20200929.qcow2"
  # Image nano OPNsense (console série) convertie en qcow2 : qemu-img convert -O qcow2 OPNsense-*-nano-amd64.img ...
  opnsense = "local:import/opnsense-nano-amd64.qcow2"

  # Ordre des liens = ordre des interfaces après net0 (management)
  #   vIOS / IOSvL2 : Gi0/1, Gi0/2, Gi0/3  |  OPNsense (e1000) : em1, em2, em3  |  Debian : ens19
  nodes = {
    "pe"       = { vm_id = 1000, links = ["vmbr11", "vmbr12"],           role = "routeur",  image = local.vios }
    "ce-1"     = { vm_id = 1001, links = ["vmbr11", "vmbr15", "vmbr13"], role = "routeur",  image = local.vios }
    "ce-2"     = { vm_id = 1002, links = ["vmbr12", "vmbr16", "vmbr13"], role = "routeur",  image = local.vios }
    "dmz-1"    = { vm_id = 1041, links = ["vmbr15", "vmbr17", "vmbr19"], role = "switch",   image = local.vios_l2 }
    "dmz-2"    = { vm_id = 1042, links = ["vmbr16", "vmbr18", "vmbr19"], role = "switch",   image = local.vios_l2 }
    "fw-1"     = { vm_id = 1051, links = ["vmbr17", "vmbr21", "vmbr14"], role = "firewall", image = local.opnsense }
    "fw-2"     = { vm_id = 1052, links = ["vmbr18", "vmbr22", "vmbr14"], role = "firewall", image = local.opnsense }
    "access-1" = { vm_id = 1021, links = ["vmbr21", "vmbr30", "vmbr31"], role = "switch",   image = local.vios_l2 }
    "access-2" = { vm_id = 1022, links = ["vmbr22", "vmbr30", "vmbr32"], role = "switch",   image = local.vios_l2 }
    "client-1" = { vm_id = 1031, links = ["vmbr31"],                     role = "computer", image = local.debian }
    "client-2" = { vm_id = 1032, links = ["vmbr32"],                     role = "computer", image = local.debian }
  }
}

module "node" {
  source = "../module/vm"

  depends_on = [proxmox_virtual_environment_network_linux_bridge.link]

  for_each       = local.nodes
  name           = each.key
  tags           = ["topologie_3", each.value.role]
  vm_id          = each.value.vm_id
  image_path     = each.value.image
  disk_interface = each.value.image == local.debian ? "scsi0" : "virtio0"
  datastore_id   = "vmdata"

  # OPNsense est un FreeBSD : type d'OS "other" et 4 Go de RAM (FRR + pfsync)
  os_type = each.value.role == "firewall" ? "other" : "l26"
  memory  = each.value.role == "firewall" ? 4096 : 2048

  nics = concat([local.mgmt], each.value.links)
}
