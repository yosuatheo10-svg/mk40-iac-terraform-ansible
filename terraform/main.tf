# 1. Jaringan virtual terisolasi (padanan VCN + subnet)
resource "docker_network" "devops_net" {
  name = "net-mk40-${var.student_identifier}"

  ipam_config {
    subnet = var.subnet_cidr
  }
}

# 2. Image server Ubuntu 24.04 + systemd + SSH (padanan image VM)
resource "docker_image" "server" {
  name         = "mk40-ubuntu-ssh:24.04"
  keep_locally = true

  build {
    context    = "${path.module}/../docker"
    dockerfile = "Dockerfile.target"
  }

  triggers = {
    dockerfile_sha = filesha1("${path.module}/../docker/Dockerfile.target")
  }
}

# 3 & 4. Disk untuk Docker di dalam server (mencegah overlay di atas overlay)
resource "docker_volume" "docker_data" {
  name = "vol-mk40-docker-${var.student_identifier}"
}

resource "docker_volume" "containerd_data" {
  name = "vol-mk40-containerd-${var.student_identifier}"
}

# 5. Server target (padanan compute instance)
resource "docker_container" "devops_vm" {
  name        = "vm-mk40-${var.student_identifier}"
  hostname    = "vm-mk40"
  image       = docker_image.server.image_id
  privileged  = true # diperlukan systemd, UFW, dan Docker di dalam container
  restart     = "unless-stopped"
  cgroupns_mode = "private"

  tmpfs = {
    "/run"      = "rw"
    "/run/lock" = "rw"
  }

  volumes {
    volume_name    = docker_volume.docker_data.name
    container_path = "/var/lib/docker"
  }

  volumes {
    volume_name    = docker_volume.containerd_data.name
    container_path = "/var/lib/containerd"
  }

  networks_advanced {
    name = docker_network.devops_net.name
  }

  # Firewall tingkat infrastruktur: hanya 2 port yang diteruskan
  ports {
    internal = 22
    external = var.ssh_port
    ip       = var.bind_address
  }

  ports {
    internal = 8080
    external = var.app_port
    ip       = var.bind_address
  }

  # Menanamkan SSH public key (tanpa password)
  upload {
    file    = "/home/ubuntu/.ssh/authorized_keys"
    content = file(pathexpand(var.ssh_public_key_path))
  }
}
