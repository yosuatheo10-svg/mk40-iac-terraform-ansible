# Panduan Menjalankan (Windows)

Perkiraan 45-90 menit, tergantung internet. Sisakan waktu sebelum jam 14.00.

## A. Persiapan (sekali saja)
1. PowerShell (Run as administrator): `wsl --install -d Ubuntu-24.04`, restart bila diminta, lalu buat username dan password Ubuntu.
2. Pasang **Docker Desktop**, buka, lalu Settings > Resources > WSL integration > aktifkan **Ubuntu-24.04** > Apply.
3. Buka aplikasi **Ubuntu**. Salin zip dari Downloads (ganti NAMAWINDOWS):
```bash
cd ~
sudo apt-get update && sudo apt-get install -y unzip
cp /mnt/c/Users/NAMAWINDOWS/Downloads/mk40-iac-terraform-ansible.zip .
unzip mk40-iac-terraform-ansible.zip
cd mk40-iac-terraform-ansible
bash scripts/install-wsl.sh
docker ps
```
Kerjakan di folder `~` (bukan `/mnt/c`), karena Ansible mengabaikan `ansible.cfg` di folder Windows.

**Cara screenshot:** `Win + Shift + S`, simpan dengan nama persis seperti di bawah. Ketik `explorer.exe docs/screenshots` untuk membuka folder tujuannya.

## B. Terraform (SC-01, SC-02)
```bash
cd ~/mk40-iac-terraform-ansible/terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform validate
terraform plan
terraform apply -auto-approve
```
**SC-01** `sc01-tahap1-terraform-plan-apply.png`: `Apply complete! Resources: 6 added` dan `vm_public_ip`.
```bash
terraform state list
docker ps
```
**SC-02** `sc02-tahap2-cloud-vm-state.png`: keluaran di atas, ditambah jendela Docker Desktop > Containers yang menampilkan `vm-mk40-42430006`.

## C. Ansible (SC-03)
```bash
cd ../ansible
ansible all -m ping
ansible-playbook site.yml      # eksekusi 1
ansible-playbook site.yml      # eksekusi 2: harus changed=0
```
**SC-03** `sc03-tahap4-ansible-idempotency.png`: kedua `PLAY RECAP` (boleh dua gambar yang digabung).

## D. Verifikasi (SC-04, SC-06)
```bash
curl -i http://127.0.0.1:8080/
ssh -i ~/.ssh/mk40_iac_key -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops_ops@127.0.0.1 "id && docker ps && sudo ufw status && ls -ld /opt/helpdesk-data"
```
**SC-04** `sc04-tahap4-verify-server-nonroot.png`
```bash
ansible-playbook site.yml | tail -4
ansible all -b -m command -a "sshd -T" | grep -Ei "^(permitrootlogin|passwordauthentication)"
curl -i http://127.0.0.1:8080/api/incidents
```
**SC-06** `sc06-tahap6-mandiri-ssh-hardening.png`

## E. Destroy & bangun ulang (SC-05)
```bash
cd ../terraform
start=$(date +%s)
terraform destroy -auto-approve
terraform apply -auto-approve
cd ../ansible && ansible-playbook site.yml
echo "Waktu total: $(( $(date +%s) - start )) detik"
```
**SC-05** `sc05-tahap5-destroy-reprovision.png`: `Destroy complete! Resources: 6 destroyed`, `Apply complete`, `PLAY RECAP`, dan waktu total.

## F. Lengkapi laporan
`nano ~/mk40-iac-terraform-ansible/README.md`: isi waktu total, lalu status **PASS/FAIL** sesuai hasil Anda.

## G. Upload ke GitHub
```bash
cd ~/mk40-iac-terraform-ansible
sudo apt-get install -y gh
gh auth login                 # GitHub.com > HTTPS > login lewat browser
git config --global user.name "Yosua Theo"
git config --global user.email "EMAIL_GITHUB_ANDA"
git init -b main
git add .
git status                    # pastikan TIDAK ada tfstate, tfvars, atau private key
git commit -m "Lab 6: IaC dengan Terraform dan Ansible"
gh repo create mk40-iac-terraform-ansible --public --source=. --push
```
Buka tautannya, pastikan gambar tampil, lalu kumpulkan di LMS slot **Praktikum Lab 6 (Pertemuan Ke-11)**.

## H. Kalau error
| Gejala | Solusi |
|---|---|
| `Cannot connect to the Docker daemon` | Buka Docker Desktop, cek WSL integration |
| `port is already allocated` | Di `terraform.tfvars` ubah `app_port = 8081` atau `ssh_port = 2223`, `apply` lagi, pakai port baru di perintah curl/ssh |
| `Pool overlaps` | Tambahkan `subnet_cidr = "10.41.0.0/24"` di `terraform.tfvars` |
| Error lain | Salin seluruh pesan errornya dan kirim ke chat |

## I. Siap-siap kalau ditanya dosen
- **Kenapa Docker, bukan Oracle?** Modul mencantumkannya sebagai Opsi 3 bagi yang tidak punya akun cloud.
- **Apa bukti idempoten?** Eksekusi kedua `changed=0`.
- **Kenapa aturan UFW dipasang sebelum diaktifkan?** Agar SSH tidak terputus.
- **Apa itu handler?** Tugas yang jalan hanya jika ada perubahan yang memanggilnya.
