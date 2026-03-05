output "server_ip" {
  description = "Control plane IP"
  value       = libvirt_domain.server.network_interface[0].addresses[0]
}

output "agent_ips" {
  description = "Worker node IPs"
  value       = [for agent in libvirt_domain.agent : agent.network_interface[0].addresses[0]]
}

output "kubeconfig_command" {
  description = "Command to retrieve kubeconfig"
  value       = "ssh ubuntu@${libvirt_domain.server.network_interface[0].addresses[0]} 'sudo cat /etc/rancher/k3s/k3s.yaml'"
}