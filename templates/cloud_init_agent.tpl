#cloud-config

hostname: ${hostname}
fqdn: ${hostname}.local

package_update: false
package_upgrade: false

packages:
  - curl

users:
  - name: ubuntu
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    ssh_authorized_keys:
      - ${ssh_public_key}

write_files:
  - path: /usr/local/bin/install-k3s-agent.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -euo pipefail
      exec >> /var/log/k3s-install.log 2>&1

      echo "=== Starting k3s agent installation $(date) ==="

      # Wait until the server is ready (it may start after agents)
      until curl -sfk https://${server_ip}:6443/ping > /dev/null 2>&1; do
        echo "Waiting for k3s server..."
        sleep 5
      done

      curl -sfL https://get.k3s.io | \
        K3S_TOKEN="${k3s_token}" \
        K3S_URL="https://${server_ip}:6443" \
        sh -s - agent

      echo "=== k3s agent installed $(date) ==="
      echo "done" > /tmp/k3s-done.txt

runcmd:
  - /usr/local/bin/install-k3s-agent.sh