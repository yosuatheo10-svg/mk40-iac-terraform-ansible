#!/usr/bin/env bash
# Memasang Terraform + Ansible di Ubuntu (WSL2)
set -euo pipefail
sudo apt-get update
sudo apt-get install -y gnupg curl wget lsb-release python3-pip openssh-client git
wget -qO- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg >/dev/null
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update
sudo apt-get install -y terraform ansible
ansible-galaxy collection install -r "$(dirname "$0")/../ansible/requirements.yml"
[ -f ~/.ssh/mk40_iac_key ] || { mkdir -p ~/.ssh; ssh-keygen -t ed25519 -C "mk40-iac-lab6" -f ~/.ssh/mk40_iac_key -N ""; }
terraform -version
ansible --version | sed -n 1p
