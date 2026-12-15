# Panduan Menjalankan Proyek

Panduan ini menjelaskan cara menjalankan infrastruktur pada repositori ini di Windows menggunakan WSL2 dan Docker Desktop.

## 1. Prasyarat

- Windows dengan WSL2 (Ubuntu 24.04)
- Docker Desktop dengan **WSL integration** aktif untuk Ubuntu 24.04
- Koneksi internet

Instal Ubuntu melalui PowerShell (Run as administrator):

```powershell
wsl --install -d Ubuntu-24.04
```

## 2. Persiapan

Jalankan di terminal Ubuntu, pada direktori home (bukan `/mnt/c`):

```bash
cd ~
git clone https://github.com/yosuatheo10-svg/mk40-iac-terraform-ansible.git
cd mk40-iac-terraform-ansible
bash scripts/install-wsl.sh
```

Skrip tersebut memasang Terraform dan Ansible, lalu membuat SSH key `~/.ssh/mk40_iac_key` jika belum ada.

## 3. Provisi Infrastruktur dengan Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform validate
terraform plan
terraform apply -auto-approve
terraform state list
```

Hasil yang diharapkan: 6 resource berhasil dibuat dan berkas `ansible/inventory.ini` terbentuk otomatis.

## 4. Konfigurasi Server dengan Ansible

```bash
cd ../ansible
ansible all -m ping
ansible-playbook site.yml
ansible-playbook site.yml
```

Eksekusi kedua digunakan untuk menguji idempotency dan harus menghasilkan `changed=0` serta `failed=0`.

## 5. Verifikasi

Memeriksa aplikasi:

```bash
curl -i http://127.0.0.1:8080/healthz
curl -i http://127.0.0.1:8080/api/incidents
```

Memeriksa akun operasional, Docker, firewall, dan direktori data:

```bash
ssh -i ~/.ssh/mk40_iac_key -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops_ops@127.0.0.1 "id && docker ps && sudo ufw status && ls -ld /opt/helpdesk-data"
```

Memeriksa konfigurasi SSH:

```bash
ansible all -b -m command -a "sshd -T" | grep -Ei "^(permitrootlogin|passwordauthentication)"
```

## 6. Destroy dan Re-provisioning

```bash
cd ../terraform
start=$(date +%s)
terraform destroy -auto-approve
terraform apply -auto-approve
cd ../ansible
ansible-playbook site.yml
echo "Waktu total: $(( $(date +%s) - start )) detik"
```

## 7. Pemecahan Masalah

| Kendala | Penyelesaian |
|---|---|
| `Cannot connect to the Docker daemon` | Pastikan Docker Desktop berjalan dan WSL integration aktif |
| `port is already allocated` | Ubah `app_port` atau `ssh_port` pada `terraform.tfvars`, lalu jalankan `terraform apply` kembali |
| `Pool overlaps` | Tambahkan `subnet_cidr = "10.41.0.0/24"` pada `terraform.tfvars` |

Jika port diubah, gunakan port yang baru pada perintah `curl` dan `ssh`.
