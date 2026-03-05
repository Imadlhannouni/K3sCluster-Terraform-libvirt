# Local K3s Cluster with Terraform + Libvirt

Provision a **K3s** cluster (1 server + N agents) on **KVM/libvirt** using Terraform.

## What this project does

- Creates a dedicated libvirt storage pool
- Downloads a base Ubuntu cloud image
- Creates a libvirt NAT network
- Deploys one K3s server node
- Deploys `agent_count` K3s worker nodes
- Configures SSH access and K3s installation automatically via cloud-init

## Prerequisites

- Linux with KVM virtualization enabled
- Libvirt/QEMU installed and running
- Terraform >= 1.0
- A local SSH public key (for example: `~/.ssh/id_rsa.pub`)

Installation example (Debian/Ubuntu):

```bash
sudo apt update
sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virtinst
sudo systemctl enable --now libvirtd
terraform version
```

> Depending on your distribution, add your user to the `libvirt` group.

## Quick start

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set at least:

- `k3s_token` (generate one with `openssl rand -hex 32`)
- `ssh_public_key_path` (path to your SSH public key)

Then run:

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

## Retrieve kubeconfig

After `apply`, run:

```bash
terraform output -raw kubeconfig_command
```

Then execute the returned command to fetch the server kubeconfig.

## Destroy the cluster

```bash
terraform destroy
```
