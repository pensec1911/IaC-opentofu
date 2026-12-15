# greenbone: Greenbone Community Edition (IaC-salt formulas/greenbone) - woechentlicher
# Schwachstellenscan des LANs. Eigene VM, weil Scanner + gvmd + Postgres + Feeds
# 3-5 GB brauchen und waehrend eines Scans CPU ziehen (capacity.md). pve01 hat nach
# docs (6 GB) 7,5 GB unter der 30-GB-Grenze; 6 GB hier lassen 1,5 GB frei.
# 2026-12-15: 9 GB (docs 6 -> 3 GB, Summe pve01 unveraendert) - Peak 4,7 von 6 GB
# vor dem ersten echten Scan, Luft fuer Scans (capacity.md).
# Disk: Feeds (VTs, SCAP, CERT), ~13 Images (+ ID-gemappte Kopien, podman README)
# und Postgres.
locals {
  node = "pve01"
}

module "vm" {
  source = "../../modules/vm-instance"

  name      = "greenbone"
  node_name = local.node
  # Feste ID: die Firewall-Regeln (firewall.tf) haengen an ihr.
  vm_id       = 111
  template_id = var.template_ids[local.node]

  ip_address = "192.168.178.32/24"
  gateway    = "192.168.178.1"

  cpu_cores = 4
  memory_mb = 9216
  disk_size = 80

  ssh_public_key      = var.ssh_public_key
  salt_master_address = "192.168.178.28"
}
