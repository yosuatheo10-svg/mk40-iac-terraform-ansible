variable "student_identifier" {
  description = "NIM untuk penamaan unik resource"
  type        = string
}

variable "docker_host" {
  description = "Alamat Docker daemon"
  type        = string
  default     = "unix:///var/run/docker.sock"
}

variable "ssh_public_key_path" {
  description = "Public key yang ditanamkan ke server target"
  type        = string
  default     = "~/.ssh/mk40_iac_key.pub"
}

variable "bind_address" {
  description = "IP laptop tempat port dibuka (127.0.0.1 = hanya laptop sendiri)"
  type        = string
  default     = "127.0.0.1"
}

variable "ssh_port" {
  description = "Port di laptop yang diteruskan ke port 22 server"
  type        = number
  default     = 2222
}

variable "app_port" {
  description = "Port di laptop yang diteruskan ke port 8080 server"
  type        = number
  default     = 8080
}

variable "subnet_cidr" {
  description = "Subnet jaringan virtual"
  type        = string
  default     = "10.40.0.0/24"
}
