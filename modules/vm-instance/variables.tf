variable "name" {
  description = "Hostname / VM-Name"
  type        = string
}

variable "node_name" {
  description = "Ziel-Proxmox-Node"
  type        = string
}

variable "template_id" {
  description = "VM-ID des Templates, von dem geklont wird"
  type        = number
}

variable "template_node_name" {
  description = "Node auf dem das Template liegt"
  type        = string
  default     = null
}

variable "vm_id" {
  description = "Optionale feste VM-ID, sonst Proxmox Auto-Assign"
  type        = number
  default     = null
}

variable "vlan_id" {
  description = "VLAN-Tag für das Netzwerk-Interface (null = untagged, flaches Netz)"
  type        = number
  default     = null
}

variable "bridge" {
  description = "Ziel-Bridge"
  type        = string
  default     = "vmbr0"
}

variable "ip_address" {
  description = "Statische IPv4-Adresse inkl. CIDR, z.B. 192.168.40.10/24"
  type        = string
}

variable "gateway" {
  description = "IPv4-Gateway"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH-Public-Key für den Cloud-Init-User"
  type        = string
}

variable "ci_username" {
  description = "Cloud-Init-Username"
  type        = string
  default     = "debian"
}

variable "cpu_cores" {
  description = "CPU-Cores für die VM"
  type        = number
  default     = 2
}

variable "cpu_type" {
  description = "QEMU-CPU-Typ (host = CPU des Nodes durchreichen; sonst z.B. x86-64-v3)"
  type        = string
  default     = "host"
}

variable "memory_mb" {
  description = "RAM in MB für die VM"
  type        = number
  default     = 2048
}

variable "disk_size" {
  description = "Disk-Größe in GB (nur relevant falls größer als Template-Disk)"
  type        = number
  default     = null
}

variable "full_clone" {
  description = "Full Clone statt Linked Clone"
  type        = bool
  default     = true
}

variable "salt_master_address" {
  description = "IP/Hostname des Salt-Masters. Wenn gesetzt, wird salt-minion installiert und darauf konfiguriert."
  type        = string
  default     = null
}

variable "install_salt_master" {
  description = "Ob zusätzlich salt-master auf dieser Instanz installiert werden soll"
  type        = bool
  default     = false
}

variable "snippets_datastore_id" {
  description = "Datastore für das Cloud-Init-Snippet (muss Content-Type 'Snippets' unterstützen, z.B. 'local')"
  type        = string
  default     = "local"
}

variable "salt_version_pin" {
  description = "apt-Pin fuer die Salt-Pakete aus dem Broadcom-Repo (Salt ist nicht mehr in Debian enthalten). Default ist die 3008-LTS-Linie."
  type        = string
  default     = "3008.*"
}

# Netz-Optionen fuer modules/cloud-init (Router-/Gateway-VMs). Alle aus = das
# Snippet bleibt byte-gleich wie bisher.
variable "wireguard" {
  description = "Optionaler WireGuard-Tunnel wg0, durchgereicht an modules/cloud-init"
  type = object({
    address     = string
    listen_port = optional(number)
    peers = list(object({
      public_key  = string
      allowed_ips = list(string)
      endpoint    = optional(string)
      keepalive   = optional(number)
    }))
  })
  default = null
}

variable "wireguard_private_key" {
  description = "Privater WireGuard-Key (OpenBao). Gesetzt = das Snippet enthaelt ein Secret, siehe salt_bootstrap_secret in main.tf."
  type        = string
  default     = null
  sensitive   = true
}

variable "ip_forward" {
  description = "IPv4-Forwarding einschalten"
  type        = bool
  default     = false
}

variable "nftables" {
  description = "Fertiger nft-Regelsatz fuer /etc/nftables.conf (null = nicht anfassen)"
  type        = string
  default     = null
}

variable "firewall" {
  description = <<-EOT
    Proxmox-Firewall an der NIC (net0 firewall=1). Filtert erst, wenn die
    Firewall der VM (firewall_options) und die des Clusters an sind — die
    Regeln stehen zentral in firewall.tf. Allein harmlos: haengt die NIC nur
    an eine fwbr-Bridge. Aendern geht per Hotplug, ohne Neustart.
  EOT
  type        = bool
  default     = true
}
