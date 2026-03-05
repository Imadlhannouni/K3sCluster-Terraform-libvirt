variable "libvirt_uri" {
  type    = string
  default = "qemu:///system"
}

variable "base_image_url" {
  type    = string
  default = "https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img"
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/id_rsa.pub"
}

variable "cluster_name" {
  type    = string
  default = "k3s"
}

# ── Control Plane ──
variable "server_memory" {
  type    = number
  default = 2048 # 2 GB in MiB
}

variable "server_vcpu" {
  type    = number
  default = 2
}

variable "server_disk_size" {
  type    = number
  default = 8589934592 # 8 GB in bytes
}

# ── Workers ──
variable "agent_count" {
  type    = number
  default = 2
}

variable "agent_memory" {
  type    = number
  default = 3072 # 3 GB in MiB
}

variable "agent_vcpu" {
  type    = number
  default = 2
}

variable "agent_disk_size" {
  type    = number
  default = 8589934592 # 8 GB in bytes
}

# ── Network ──
variable "network_cidr" {
  type    = string
  default = "192.168.110.0/24"
}

variable "k3s_token" {
  type      = string
  sensitive = true # Terraform will mask this value in logs
}