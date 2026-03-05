terraform {
  required_version = ">= 1.0"

  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "~> 0.7"
    }
  }
}

provider "libvirt" {
  uri = var.libvirt_uri
}

# ─────────────────────────────────────────────
# SHARED STORAGE POOL
# A single pool for the whole cluster.
# ─────────────────────────────────────────────
resource "libvirt_pool" "k3s" {
  name = "${var.cluster_name}-pool"
  type = "dir"

  path = "/var/lib/libvirt/images/${var.cluster_name}"
}

# ─────────────────────────────────────────────
# SHARED BASE IMAGE
# Downloaded once, then used by all nodes through
# a backing store (copy-on-write).
# Without this, we would copy 1.5 GB × 3 = 4.5 GB.
# ─────────────────────────────────────────────
resource "libvirt_volume" "ubuntu_base" {
  name   = "ubuntu-base.img"
  pool   = libvirt_pool.k3s.name
  source = var.base_image_url
  format = "qcow2"
}

# ─────────────────────────────────────────────
# VIRTUAL NETWORK
# ─────────────────────────────────────────────
resource "libvirt_network" "k3s_net" {
  name      = "${var.cluster_name}-net"
  mode      = "nat"
  domain    = "k3s.local"
  addresses = [var.network_cidr]
  autostart = true

  # DNS enabled: VMs can resolve each other by hostname
  dns {
    enabled    = true
    local_only = false
  }
}

# ─────────────────────────────────────────────
# CONTROL PLANE
# ─────────────────────────────────────────────
resource "libvirt_volume" "server_disk" {
  name           = "${var.cluster_name}-server.img"
  pool           = libvirt_pool.k3s.name
  base_volume_id = libvirt_volume.ubuntu_base.id # backing store
  size           = var.server_disk_size
  format         = "qcow2"
}

resource "libvirt_cloudinit_disk" "server_init" {
  name = "${var.cluster_name}-server-init.iso"
  pool = libvirt_pool.k3s.name

  user_data = templatefile("${path.module}/templates/cloud_init_server.tpl", {
    hostname       = "${var.cluster_name}-server"
    k3s_token      = var.k3s_token
    ssh_public_key = file(pathexpand(var.ssh_public_key_path))
  })

  network_config = <<-EOF
    version: 2
    ethernets:
      ens3:
        dhcp4: true
  EOF
}

resource "libvirt_domain" "server" {
  name      = "${var.cluster_name}-server"
  memory    = var.server_memory
  vcpu      = var.server_vcpu
  autostart = true

  cloudinit = libvirt_cloudinit_disk.server_init.id

  network_interface {
    network_id     = libvirt_network.k3s_net.id
    hostname       = "${var.cluster_name}-server"
    wait_for_lease = true # wait for DHCP IP before continuing
  }

  disk {
    volume_id = libvirt_volume.server_disk.id
  }

  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }

  cpu {
    mode = "host-passthrough"
  }
}

# ─────────────────────────────────────────────
# WORKERS
# We use count to create N workers with
# a single resource. Terraform creates:
#   libvirt_domain.agent[0] → worker-1
#   libvirt_domain.agent[1] → worker-2
# ─────────────────────────────────────────────
resource "libvirt_volume" "agent_disk" {
  count          = var.agent_count # repeated N times
  name           = "${var.cluster_name}-agent-${count.index + 1}.img"
  pool           = libvirt_pool.k3s.name
  base_volume_id = libvirt_volume.ubuntu_base.id
  size           = var.agent_disk_size
  format         = "qcow2"
}

resource "libvirt_cloudinit_disk" "agent_init" {
  count = var.agent_count
  name  = "${var.cluster_name}-agent-${count.index + 1}-init.iso"
  pool  = libvirt_pool.k3s.name

  user_data = templatefile("${path.module}/templates/cloud_init_agent.tpl", {
    hostname       = "${var.cluster_name}-agent-${count.index + 1}"
    k3s_token      = var.k3s_token
    ssh_public_key = file(pathexpand(var.ssh_public_key_path))
    # The server IP is retrieved from the server resource
    server_ip = libvirt_domain.server.network_interface[0].addresses[0]
  })

  network_config = <<-EOF
    version: 2
    ethernets:
      ens3:
        dhcp4: true
  EOF
}

resource "libvirt_domain" "agent" {
  count     = var.agent_count
  name      = "${var.cluster_name}-agent-${count.index + 1}"
  memory    = var.agent_memory
  vcpu      = var.agent_vcpu
  autostart = true

  cloudinit = libvirt_cloudinit_disk.agent_init[count.index].id

  network_interface {
    network_id     = libvirt_network.k3s_net.id
    hostname       = "${var.cluster_name}-agent-${count.index + 1}"
    wait_for_lease = true
  }

  disk {
    volume_id = libvirt_volume.agent_disk[count.index].id
  }

  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }

  cpu {
    mode = "host-passthrough"
  }
}