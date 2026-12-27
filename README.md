# Local K3s cluster with Terraform and libvirt

[![Terraform validation](https://github.com/Imadlhannouni/K3sCluster-Terraform-libvirt/actions/workflows/validate.yml/badge.svg?branch=master)](https://github.com/Imadlhannouni/K3sCluster-Terraform-libvirt/actions/workflows/validate.yml)

A reproducible Kubernetes lab on a Linux workstation: provision one K3s control-plane VM and a configurable number of worker VMs with Terraform, KVM/libvirt and cloud-init.

## Architecture

```mermaid
flowchart TB
  TF["Terraform + libvirt provider"] --> P["Shared libvirt storage pool"]
  TF --> NET["NAT network + DHCP/DNS"]
  P --> IMG["Ubuntu cloud image"]
  IMG --> S["K3s server VM"]
  IMG --> A1["K3s agent VM"]
  IMG --> AN["Additional agent VMs"]
  NET --- S
  NET --- A1
  NET --- AN
  A1 -->|"Join Kubernetes API"| S
  AN -->|"Join Kubernetes API"| S
```

### What this demonstrates

- Infrastructure as Code with reusable variables and a configurable worker count.
- Copy-on-write VM disks backed by a shared Ubuntu cloud image.
- Automated SSH key injection and K3s installation using cloud-init.
- A shared virtual network with DHCP and DNS.
- Worker bootstrap that waits for the control plane before joining.

The default topology is **one server and two agents**. The VM resources, network CIDR, SSH public key path and cluster name are configurable. This is a local learning lab, not a production or highly available Kubernetes design.

## Prerequisites

- Linux host with KVM virtualization enabled, libvirt/QEMU running and permission to use the configured libvirt connection.
- Terraform >= 1.0 (the repository uses the `dmacvicar/libvirt` 0.7-series provider).
- A local SSH key pair; configure the path to the public key.
- Enough host capacity: the provided example allocates 8 GiB of guest RAM and 6 virtual CPUs in total, plus disk and host overhead.

Example on Debian/Ubuntu:

```bash
sudo apt update
sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virtinst
sudo systemctl enable --now libvirtd
terraform version
```

Depending on your distribution, grant your user appropriate libvirt permissions.

## Quick start

Run these commands from the repository root (where `main.tf` is located):

```bash
git clone https://github.com/Imadlhannouni/K3sCluster-Terraform-libvirt.git
cd K3sCluster-Terraform-libvirt
cp terraform.tfvars.example terraform.tfvars
openssl rand -hex 32
```

Set the generated value as `k3s_token` in your local `terraform.tfvars` and check your `ssh_public_key_path`. Adjust `agent_count` and VM resources to fit your host; ensure the NAT subnet does not overlap with an existing network.

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Review the plan before applying. Terraform creates the VMs, while cloud-init finishes installing K3s asynchronously inside them.

## Verify the cluster

Once cloud-init has completed, check the nodes and system pods from the control plane:

```bash
SERVER_IP="$(terraform output -raw server_ip)"
ssh "ubuntu@$SERVER_IP" 'sudo k3s kubectl get nodes -o wide'
ssh "ubuntu@$SERVER_IP" 'sudo k3s kubectl get pods -A'
```

You should see a control-plane node and the number of agents specified in `agent_count`. Wait for the nodes to be Ready before deploying applications. These commands are a verification checklist; the output depends on your environment.

To see the command that retrieves the cluster kubeconfig:

```bash
terraform output -raw kubeconfig_command
```

Treat the retrieved kubeconfig as a secret. For access from the host, the server address in the kubeconfig may need to point to the VM's actual IP instead of localhost; for the lab, running `kubectl` over SSH avoids that extra setup.

## Continuous integration

GitHub Actions runs `terraform init -backend=false` and `terraform validate` on pushes and pull requests. No infrastructure is created by the workflow; actual VM provisioning and cluster readiness must be checked on a KVM-capable host.

## Project layout

```text
main.tf                           # libvirt resources, VMs, network and storage
variables.tf                      # configurable cluster settings
outputs.tf                        # node IPs and kubeconfig retrieval command
terraform.tfvars.example          # safe configuration template
templates/
  cloud_init_server.tpl           # control-plane bootstrap
  cloud_init_agent.tpl            # worker bootstrap
```

## Troubleshooting

- VMs fail to start: check KVM availability, libvirt permissions and host resources.
- Nodes do not join: check the server and agent installation logs (`/var/log/k3s-install.log`) and network reachability.
- K3s is not immediately Ready: cloud-init may still be running; review its status in the VM.

## Security and limitations

- Never commit `terraform.tfvars`, kubeconfig, private keys, Terraform plans or state. They can contain sensitive values even when Terraform marks variables as sensitive.
- The example uses an unversioned K3s installation script and a lab configuration, including local passwordless sudo and permissive kubeconfig file mode. Do not expose the lab externally; harden these settings before adapting it for other environments.
- A single control plane is not highly available; backups, upgrades, network policies and production access control are outside the scope of this lab.
- The bundled Traefik and ServiceLB components are disabled by the server bootstrap.

## Clean up

When the lab is no longer needed, review the destroy plan and run:

```bash
terraform plan -destroy
terraform destroy
```

This removes resources managed by the configuration. Back up anything you need first.
