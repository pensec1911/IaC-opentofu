locals {
  needs_salt_bootstrap = var.install_salt_master || var.salt_master_address != null

  # Snippet mit WireGuard-Private-Key: eigene Resource, die Aenderungen am
  # Inhalt ignoriert. Der Plan-/Drift-Job in CI liest keine WireGuard-Keys und
  # rendert einen Platzhalter — ohne ignore_changes meldete er bei jedem Lauf
  # Drift. Bootstrap-Aenderung fuer so eine VM: `-replace` auf Snippet + VM.
  bootstrap_has_secret = local.needs_salt_bootstrap && nonsensitive(var.wireguard_private_key != null)

  # Fester File-ID-String statt Referenz auf die Snippet-Resource. vendor-data
  # wird nur beim ersten Boot gelesen — referenziert die VM die Resource
  # direkt, baut OpenTofu bei jeder Textaenderung am Bootstrap die komplette VM
  # neu, ohne dass das auf der laufenden VM irgendetwas bewirken wuerde.
  # Rebuild bei Bedarf bewusst ueber `tofu apply -replace=...`.
  salt_bootstrap_file_id = "${var.snippets_datastore_id}:snippets/${var.name}-salt-bootstrap.yaml"
}

# Gemeinsames Bootstrap mit oci/ (modules/cloud-init).
module "cloud_init" {
  source = "../cloud-init"

  install_salt_master   = var.install_salt_master
  salt_master_address   = var.salt_master_address
  salt_version_pin      = var.salt_version_pin
  wireguard             = var.wireguard
  wireguard_private_key = var.wireguard_private_key
  ip_forward            = var.ip_forward
  nftables              = var.nftables
}

resource "proxmox_virtual_environment_file" "salt_bootstrap" {
  count = local.needs_salt_bootstrap && !local.bootstrap_has_secret ? 1 : 0

  content_type = "snippets"
  datastore_id = var.snippets_datastore_id
  node_name    = var.node_name

  source_raw {
    file_name = "${var.name}-salt-bootstrap.yaml"
    data      = module.cloud_init.rendered
  }
}

resource "proxmox_virtual_environment_file" "salt_bootstrap_secret" {
  count = local.bootstrap_has_secret ? 1 : 0

  content_type = "snippets"
  datastore_id = var.snippets_datastore_id
  node_name    = var.node_name

  source_raw {
    file_name = "${var.name}-salt-bootstrap.yaml"
    data      = module.cloud_init.rendered
  }

  lifecycle {
    ignore_changes = [source_raw]
  }
}

resource "proxmox_virtual_environment_vm" "this" {
  # Ohne die Resource-Referenz in vendor_data_file_id muss die Reihenfolge
  # explizit sein: das Snippet muss hochgeladen sein, bevor die VM bootet.
  depends_on = [
    proxmox_virtual_environment_file.salt_bootstrap,
    proxmox_virtual_environment_file.salt_bootstrap_secret,
  ]

  name      = var.name
  node_name = var.node_name
  vm_id     = var.vm_id

  # Kein automatischer Reboot, wenn eine Aenderung nur beim Kaltstart greift
  # (z.B. discard unten): ein volles apply wuerde sonst alle VMs auf einmal
  # neu starten, auch forgejo mit dem State-Backend mitten im apply. Solche
  # Aenderungen bleiben in Proxmox "pending" bis zu einem kontrollierten
  # "qm reboot <id>" (wendet pending an; ein Reboot im Gast tut das nicht).
  reboot_after_update = false

  clone {
    vm_id     = var.template_id
    node_name = coalesce(var.template_node_name, var.node_name)
    full      = var.full_clone
  }

  cpu {
    cores = var.cpu_cores
    # Ohne type nimmt der Provider qemu64: kein SSE4.2/AVX/AVX2, Software-
    # Transcoding (jellyfin, x264) und alles Vektorisierte laeuft deutlich
    # langsamer. Live-Migration gibt es hier nicht (kein Shared Storage),
    # also spricht nichts gegen die echte CPU des Nodes. Greift erst beim
    # Kaltstart ("qm reboot <id>", reboot_after_update = false).
    type = var.cpu_type
  }

  memory {
    dedicated = var.memory_mb
  }

  dynamic "disk" {
    for_each = var.disk_size != null ? [1] : []
    content {
      datastore_id = "local-lvm"
      interface    = "scsi0"
      size         = var.disk_size
      # local-lvm ist thin: ohne discard gibt fstrim im Gast geloeschte Bloecke
      # nie an den Pool zurueck (pve03 stand bei 92 % bei ~47 GB realer Nutzung).
      discard = "on"
    }
  }

  network_device {
    bridge   = var.bridge
    vlan_id  = var.vlan_id
    firewall = var.firewall
  }

  initialization {
    vendor_data_file_id = local.needs_salt_bootstrap ? local.salt_bootstrap_file_id : null

    ip_config {
      ipv4 {
        address = var.ip_address
        gateway = var.gateway
      }
    }

    user_account {
      username = var.ci_username
      keys     = [var.ssh_public_key]
    }
  }
}
