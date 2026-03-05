#cloud-config

hostname: ${hostname}
fqdn: ${hostname}.local

package_update: false
package_upgrade: false

packages:
  - curl
  - vim
  - htop

users:
  - name: ubuntu
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    ssh_authorized_keys:
      - ${ssh_public_key}

write_files:
  - path: /usr/local/bin/install-k3s-server.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -euo pipefail
      exec >> /var/log/k3s-install.log 2>&1  # Log everything for troubleshooting

      echo "=== Starting k3s server installation $(date) ==="

      curl -sfL https://get.k3s.io | K3S_TOKEN="${k3s_token}" sh -s - server \
        --disable traefik \
        --disable servicelb \
        --write-kubeconfig-mode 644

      echo "=== k3s server installed $(date) ==="
      echo "done" > /tmp/k3s-done.txt

runcmd:
  - /usr/local/bin/install-k3s-server.sh