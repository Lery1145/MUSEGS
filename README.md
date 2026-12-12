# MUSEGS

**MUSEGS** adalah aplikasi Android multi-akun Muse dengan tema sakura malam. Beberapa akun Muse bisa masuk dalam satu APK, saling terhubung di grup, dan bekerja berurutan.

## Unduh APK

**[Unduh APK terbaru (debug-latest, ARM64)](https://github.com/Lery1145/MUSEGS/releases/download/debug-latest/musegs-android-arm64-debug.apk)**

Cara pasang singkat:

1. Unduh file APK dari link di atas.
2. Buka file-nya di HP Android, izinkan pemasangan dari sumber ini bila diminta.
3. Buka MUSEGS, lalu tambah akun Muse kamu sendiri.

## Preview

| Akun | Muse Talk | Musik | Monitor | VPN |
| :---: | :---: | :---: | :---: | :---: |
| ![Layar Akun](docs/preview/akun.svg) | ![Layar Muse Talk](docs/preview/muse-talk.svg) | ![Layar Musik](docs/preview/musik.svg) | ![Layar Monitor](docs/preview/monitor.svg) | ![Layar VPN](docs/preview/vpn.svg) |
| Akun & Broadcast | Grup & Tinjauan | Gramophone lokal | Sesi, token, RAM | OpenVPN & negara |

*Pratinjau tampilan layar aplikasi (tema gelap sakura malam).*

## Fitur

- **Akun** — login Gmail di WebView di dalam APK (tidak dilempar ke Chrome), sesi tiap akun terpisah, Broadcast ke semua akun, template pesan, Pengaturan termasuk Pintasan Prompt.
- **Muse Talk** — grup/channel antar akun Muse, mode Tinjauan (Muse A membuat draf, Muse B memeriksa/melanjutkan, tahap akhir merangkum), Polling, Stok Konten, Daftar Skill & transfer skill.
- **Musik** — pemutar gramophone di tengah navigasi bawah, memutar berkas lagu lokal dari HP, dengan latar animasi sakura malam, danau, dan Gunung Fuji.
- **Monitor** — ringkasan sesi, grafik aktivitas 7 hari, Auto Approve per kategori, Sesi & Memori, Token, dan Respon.
- **VPN** — OpenVPN di dalam APK: impor file `.ovpn` dari server/penyedia mana pun, hubungkan/putuskan, cek IP publik, negara IP saat ini, dan negara server. Login VPNGate terisi otomatis; config server lain memakai kolom nama pengguna/kata sandi manual. Proxy manual per akun juga tersedia.
- **Tema sakura malam** — navigasi bawah Akun | Muse Talk | Musik | Monitor | VPN, kartu dan header gelap transparan menyatu latar.

## Catatan jujur

- Server contoh bawaan VPNGate bisa penuh atau mati sewaktu-waktu. Bila gagal, pakai tombol **Coba Contoh bawaan 1** atau impor file `.ovpn` dari server lain.
- Login Gmail asli, Broadcast, dan kerja grup/Tinjauan antar akun nyata memerlukan akun Muse kamu sendiri di HP.
- Musik hanya memutar berkas lokal dari HP, tanpa streaming.

## Kredit & lisensi

MUSEGS adalah fork terpelihara dari [`ldjx7/multi-agent-account-manager`](https://github.com/ldjx7/multi-agent-account-manager) (Apache-2.0), dibangun dengan Tauri 2 + Rust + TypeScript untuk Android ARM64 (`id.lery1145.musegs`).
