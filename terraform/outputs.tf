output "vm_public_ip" {
  description = "Alamat server target (lokal)"
  value       = var.bind_address
}

output "ssh_connection_command" {
  value = "ssh -i ~/.ssh/mk40_iac_key -p ${var.ssh_port} ubuntu@${var.bind_address}"
}

# 6. Inventory Ansible dibuat otomatis
resource "local_file" "ansible_inventory" {
  content = <<-EOT
    [target_servers]
    mk40-vm ansible_host=${var.bind_address} ansible_port=${var.ssh_port} ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/mk40_iac_key

    [target_servers:vars]
    student_identifier=${var.student_identifier}
  EOT

  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"

  depends_on = [docker_container.devops_vm]
}
