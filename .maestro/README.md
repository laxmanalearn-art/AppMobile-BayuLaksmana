# Automation Test Maestro (E2E)

Folder `.maestro/` berisi skenario pengujian otomatis end-to-end sesuai alur utama aplikasi:

1. `01_login.yaml` — Login Firebase Auth dan verifikasi masuk ke Dashboard.
2. `02_profile_and_notifications.yaml` — Membuka halaman Profil terpisah dan Kotak Masuk notifikasi.
3. `03_chat_and_tracking.yaml` — Membuka daftar Chat, Pilih Kontak, Chat Streak & Badge, dan Riwayat Tracking Lari.
4. `04_logout.yaml` — Logout dan kembali ke layar Login.

## Cara Menjalankan

1. Pastikan **MySQL (XAMPP)**, **backend `notification_api` (`python app.py`)**, dan **ngrok** (jika memakai URL ngrok) sedang berjalan.
2. Pastikan **Android Emulator** atau **HP (USB Debugging)** terhubung (`adb devices`) dan aplikasi `com.example.soal2_profil_app` sudah ter-install.
3. Jalankan seluruh skenario berurutan dengan mengisi `EMAIL` dan `PASSWORD` akun demo Firebase:

```powershell
maestro test -e EMAIL="email_kamu@gmail.com" -e PASSWORD="password_kamu" .maestro/
```
