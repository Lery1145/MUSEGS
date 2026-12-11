# VPN di MUSEGS (VPNGate / OpenVPN bawaan)

## Profil awal

MUSEGS membawa dua server VPNGate yang sudah diuji handshake OpenVPN
pada 2026-12-11 (PUSH_REPLY diterima, IP tunnel diberikan server):

- Utama: `219.100.37.195`, port `443`, protokol `TCP`,
  file `assets/vpn/vpngate_219.100.37.195_tcp_443.ovpn`
- Cadangan: `219.100.37.101`, port `443`, protokol `TCP`,
  file `assets/vpn/vpngate_219.100.37.101_tcp_443.ovpn`
- Server lama `219.100.37.55:1195 UDP` sudah tidak ada di daftar
  VPNGate dan tidak menjawab handshake, jadi diganti. Server SoftEther
  hanya menawarkan cipher `AES-128-CBC`; config tanpa CBC gagal
  negosiasi cipher setelah PUSH_REPLY, jadi CBC wajib dipertahankan.
- Detail lengkap: `assets/vpn/vpngate-default.json`
- Sumber daftar server: https://www.vpngate.net/en/

Sertifikat dan kunci di file `.ovpn` itu adalah contoh publik VPNGate
(SoftEther), bukan kredensial pribadi.

## Cara memakai

VPN menyala **di dalam aplikasi** (mesin OpenVPN3 tertanam
`io.github.tim06:openvpn`, Apache-2.0, lewat `VpnService` Android).
Tidak perlu aplikasi OpenVPN Connect terpisah.

- Tab **VPN** di navigasi bawah menampilkan status nyata
  (Mati / Menghubungkan / Terhubung + IP publik hasil cek), saklar
  **Nyalakan VPN / Matikan VPN**, dan pengaturan
  **Nyalakan otomatis saat aplikasi dibuka** (bawaan aktif).
- Pertama kali, Android meminta izin VPN sistem — pilih **Izinkan**.
  Izin ini wajib dari Android dan tidak bisa dilewati aplikasi mana pun.
  Setelah itu VPN menyala otomatis tiap aplikasi dibuka.
- Saat tunnel terhubung, lalu lintas aplikasi — termasuk WebView
  muse.ai dan protokol langsung — lewat VPNGate, jadi IP yang
  terdeteksi muse.ai adalah IP VPNGate. Tombol **Cek IP publik**
  membuktikannya dari dalam aplikasi.
- Matikan VPN dulu saat meminta kode verifikasi Gmail, karena IP
  VPNGate publik kadang ditahan saat minta kode.
- Proxy per-akun (HTTP/SOCKS5) tetap ada di balik **Lanjutan** di form
  tambah akun untuk yang membutuhkannya.

Salinan file yang dipakai aplikasi ada di `public/vpn/` (ikut ter-bundle
ke APK); salinan sumbernya tetap di `assets/vpn/`. Kalau mengganti
profil, ganti kedua salinan itu dan sesuaikan daftar `VPN_SERVERS`
(`src/main.ts`). Host/port/proto tunnel dibaca `MusegsVpn.kt` dari
isi config itu sendiri.

## Ganti dengan file `.ovpn` lain

1. Unduh file `.ovpn` baru dari https://www.vpngate.net/en/ (pilih server
   dengan ping kecil dan kecepatan besar).
2. Ganti file di `assets/vpn/` dan `public/vpn/` dengan file baru itu.
3. Perbarui `vpngate-default.json` dan `VPN_SERVERS` di `src/main.ts`
   sesuai isi `remote` di file baru, lalu uji handshake server baru
   sebelum menjadikannya bawaan.
4. Commit dan push — build berikutnya memakai profil baru.
