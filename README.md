# Laporan Praktikum Modul 5 (Pertemuan 11 - Lab 6)
## Infrastructure as Code dengan Terraform dan Ansible

## 1. Identitas Praktikan & Arsitektur IaC

| Item | Keterangan |
|---|---|
| Nama Lengkap | Yosua Theo Fraktus Michael Jagga Wali |
| NIM | 42430006 |
| Repositori | https://github.com/yosuatheo10-svg/mk40-iac-terraform-ansible |
| Provider | Opsi 3 (Alternatif Lokal): Terraform provider `kreuzwerker/docker`, Docker Desktop + WSL2 |
| Total waktu re-provisioning (destroy → live) | **... menit ... detik** |

```
Laptop (WSL2: Terraform + Ansible)
   |  terraform apply          -> network, image, 2 volume, server, inventory.ini
   |  ansible-playbook (SSH)   -> user, UFW, Docker, aplikasi, SSH hardening
   v
127.0.0.1:2222 -> Server Ubuntu 24.04 :22
127.0.0.1:8080 -> Server Ubuntu 24.04 :8080 -> campus-helpdesk-api (non-root)
```

### Penyesuaian dari modul (cloud → lokal)

| Contoh modul (OCI) | Di repositori ini |
|---|---|
| VCN + subnet | `docker_network` |
| Image Ubuntu 24.04 | `docker_image` dari `docker/Dockerfile.target` |
| Compute instance | `docker_container` (systemd + SSH) |
| Security list 22 & 8080 | Hanya 2 port yang diteruskan, ditambah UFW di dalam server |
| Boot volume | 2 `docker_volume` |
| `local_file` inventory | Sama |

**Keterbatasan:** server target adalah container `privileged`, bukan VM penuh, sehingga masih memakai kernel host. Cara ini cocok untuk latihan, bukan produksi.

## 2. Analisis Konseptual

### 2.1 Pemisahan tanggung jawab Terraform vs. Ansible
Terraform mengurus **keberadaan** infrastruktur: jaringan, disk, dan server. Ansible mengurus **isi** server: akun, firewall, paket, dan aplikasi. Keduanya deklaratif pada tingkat masing-masing: kita menulis kondisi akhir yang diinginkan, lalu alat menghitung apa yang perlu diubah.

Skrip Bash bersifat imperatif: menulis urutan perintah. Saat dijalankan ulang, `useradd` gagal karena user sudah ada, `docker run` bentrok nama, dan baris konfigurasi yang ditambahkan dengan `>>` menjadi ganda, kecuali kita menulis sendiri semua pengecekannya. Skrip juga tidak tahu sumber daya apa yang pernah dibuat, sehingga penghapusan harus ditulis terpisah. Dengan Terraform, urutan pembuatan mengikuti dependensi dan `destroy` menghapus tepat yang dicatat. Pemisahan ini juga membuat server bisa diganti (lokal ke cloud) dengan mengubah bagian Terraform, sementara role Ansible sebagian besar tetap.

### 2.2 State management (`terraform.tfstate`)
State adalah berkas JSON yang memetakan resource di kode ke ID objek nyata (ID container, network, volume). Saat `plan`, Terraform membandingkan kode, state, dan kondisi nyata untuk menentukan `+ create`, `~ update`, atau `- destroy`.

- **Jika state hilang:** Terraform menganggap belum ada apa-apa. `apply` akan mencoba membuat ulang dan gagal karena nama atau port bentrok, sedangkan `destroy` tidak menghapus apa pun. Objek lama harus di-`import` atau dihapus manual.
- **Jika diedit manual:** pemetaan bisa rusak, sehingga Terraform dapat menghapus objek yang salah atau menolak membaca berkasnya. Perubahan sebaiknya lewat `terraform state` atau `terraform import`.
- **Keamanan:** state dapat memuat data sensitif dalam bentuk teks biasa, sehingga dimasukkan ke `.gitignore`. Untuk kerja tim dipakai remote backend dengan penguncian.

### 2.3 Pembuktian idempotency (`changed=0`)
Setiap modul memeriksa kondisi sekarang sebelum bertindak:

| Modul | Yang diperiksa | Hasil bila sudah sesuai |
|---|---|---|
| `apt` | paket sudah terpasang (dpkg), umur cache | tidak memasang apa pun |
| `user` | entri akun, shell, keanggotaan grup | tidak mengubah akun |
| `ufw` | aturan dan status yang sudah aktif | aturan tidak digandakan |
| `lineinfile` | ada tidaknya baris yang cocok dengan `regexp` dan isinya | berkas tidak ditulis ulang |
| `docker_image_build` | tag image sudah ada (`rebuild: never`) | tidak membangun ulang |
| `docker_container` | konfigurasi container yang berjalan | tidak membuat ulang |

Handler `Restart SSH Service` hanya berjalan bila `lineinfile` benar-benar mengubah berkas, jadi pada eksekusi kedua SSH tidak di-restart. Playbook ini tidak memakai modul `shell` atau `command`.

**Catatan teknis:**
- `PermitRootLogin` dan `PasswordAuthentication` ditaruh di baris paling atas `sshd_config`, karena sshd memakai nilai pertama yang dibaca dan berkas di `sshd_config.d/` dimuat lewat `Include` di bagian atas.
- Port yang dipublikasikan Docker dapat melewati aturan UFW. Karena itu container aplikasi memakai `network_mode: host`, agar port 8080 benar-benar diatur UFW.
- Tag image dihitung dari isi folder `app/`, sehingga image hanya dibangun ulang bila kode berubah.

## 3. Bukti Screenshot & Logbook Pengujian

### SC-01 Terraform plan & apply
![SC-01](docs/screenshots/sc01-tahap1-terraform-plan-apply.png)

### SC-02 Server aktif & terraform state
![SC-02](docs/screenshots/sc02-tahap2-cloud-vm-state.png)

### SC-03 Idempotency Ansible
![SC-03](docs/screenshots/sc03-tahap4-ansible-idempotency.png)

### SC-04 Verifikasi user non-root, Docker, UFW
![SC-04](docs/screenshots/sc04-tahap4-verify-server-nonroot.png)

### SC-05 Destroy & re-provisioning
![SC-05](docs/screenshots/sc05-tahap5-destroy-reprovision.png)

### SC-06 API mandiri & SSH hardening
![SC-06](docs/screenshots/sc06-tahap6-mandiri-ssh-hardening.png)

### Tabel Logbook Verifikasi

| Kode | Skenario | Bukti | Indikator | Status |
|---|---|---|---|---|
| IAC-01 | Provisi server, jaringan, port via `terraform apply` | SC-01 | 6 resource dibuat lewat CLI | ... |
| IAC-02 | Validasi state & server aktif | SC-02 | `terraform state list` valid, server berjalan | ... |
| IAC-03 | Idempotency playbook (run 1 vs run 2) | SC-03 | Run 2: `changed=0 failed=0` | ... |
| IAC-04 | User non-root, Docker, UFW | SC-04 | `devops_ops` di grup `docker`, UFW aktif 22 & 8080 | ... |
| IAC-05 | Destroy & re-provisioning | SC-05 | Bersih saat destroy, identik saat apply | ... |
| IAC-06 | Custom API & SSH hardening | SC-06 | `PermitRootLogin no`, `/api/incidents` 200 | ... |
