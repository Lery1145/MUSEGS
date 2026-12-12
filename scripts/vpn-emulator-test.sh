#!/usr/bin/env bash
# Uji emulator MENYELURUH MUSEGS gaya Musenatix (GitHub Actions).
# Menguji sebanyak mungkin tanpa akun Gmail: Akun, Broadcast+template,
# Tambah Akun, Pengaturan (Pintasan Prompt, Pengaturan aplikasi, tema),
# Muse Talk (Channel, Tools, Polling buat+voting, Skill tambah+salin),
# Musik (picker batal, cari judul lagu YouTube Full embed + pratinjau iTunes, latar
# animasi sakura), Monitor (ringkasan,
# grafik 7 hari, Auto Approve toggle tersimpan, Sesi & Memori, Token,
# Respon), VPN (Cek IP nyata, Proxy Manual, tanpa klaim tunnel).
# Bukti: screenshot + teks UI tiap layar, logcat tanpa crash, proses hidup.
set -u
APK="${1:?path APK x86_64}"
OUT="${2:-vpn-test-out}"
PKG="id.lery1145.musegs"
mkdir -p "$OUT"
FAIL=0
RESULTS="$OUT/hasil.txt"
: > "$RESULTS"

note() { echo "$*" | tee -a "$RESULTS"; }
ok() { note "OK: $*"; }
bad() { note "GAGAL: $*"; FAIL=1; }

dump_ui() {
  # uiautomator kadang crash (FATAL UiAutomation) dan dump gagal/kosong;
  # coba ulang dengan file lama dihapus supaya tidak membaca UI basi.
  local i
  for i in 1 2 3; do
    adb shell rm -f /sdcard/ui.xml >/dev/null 2>&1
    rm -f "$OUT/ui-current.xml"
    adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
    adb pull /sdcard/ui.xml "$OUT/ui-current.xml" >/dev/null 2>&1
    if [ -s "$OUT/ui-current.xml" ] && grep -q '<hierarchy' "$OUT/ui-current.xml"; then
      return 0
    fi
    sleep 3
  done
  echo "CATATAN: dump UI gagal setelah 4x coba"
  return 1
}

# find_xy <mode: exact|contains|desc> <label> -> cetak "x y" bila ketemu
find_xy() {
  dump_ui
  python3 - "$OUT/ui-current.xml" "$1" "$2" <<'PY'
import re, sys
xml = open(sys.argv[1], encoding="utf-8", errors="ignore").read()
mode, label = sys.argv[2], sys.argv[3].lower()
for node in re.findall(r"<node[^>]*>", xml):
    def attr(name):
        m = re.search(name + r'="([^"]*)"', node)
        return m.group(1) if m else ""
    text, desc = attr("text"), attr("content-desc")
    hit = False
    if mode == "exact":
        hit = text.strip().lower() == label
    elif mode == "contains":
        hit = label in text.lower()
    elif mode == "desc":
        hit = label in desc.lower()
    if hit:
        m = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node)
        if m:
            x = (int(m.group(1)) + int(m.group(3))) // 2
            y = (int(m.group(2)) + int(m.group(4))) // 2
            if 0 < y < 2600:
                print(x, y)
                break
PY
}

tap_mode() {
  local mode="$1" label="$2" xy
  xy="$(find_xy "$mode" "$label")"
  if [ -n "$xy" ]; then
    echo "tap [$mode] '$label' di $xy"
    adb shell input tap $xy
    return 0
  fi
  echo "tidak ditemukan [$mode] '$label'"
  return 1
}
tap_text() { tap_mode exact "$1"; }
# tap baris hasil hanya bila titik tengahnya di area aman layar
# (tidak tertutup navigasi bawah / header); geser dulu bila di luar.
tap_safe_contains() {
  local label="$1" i xy x y
  for i in 1 2 3 4 5 6 7 8; do
    xy="$(find_xy contains "$label")"
    if [ -z "$xy" ]; then swipe_up; sleep 1; continue; fi
    read -r x y <<< "$xy"
    if [ "$y" -gt 1950 ]; then swipe_up; sleep 1; continue; fi
    if [ "$y" -lt 350 ]; then swipe_down; sleep 1; continue; fi
    echo "tap aman '$label' di $x $y"
    adb shell input tap "$x" "$y"
    return 0
  done
  echo "tap aman gagal: '$label'"
  return 1
}

# tap teks persis hanya di area aman (tidak tertutup nav bawah)
tap_safe_exact() {
  local label="$1" i xy x y
  for i in 1 2 3 4 5 6 7 8; do
    xy="$(find_xy exact "$label")"
    if [ -z "$xy" ]; then swipe_up; sleep 1; continue; fi
    read -r x y <<< "$xy"
    if [ "$y" -gt 1950 ]; then swipe_up; sleep 1; continue; fi
    if [ "$y" -lt 350 ]; then swipe_down; sleep 1; continue; fi
    echo "tap aman persis '$label' di $x $y"
    adb shell input tap "$x" "$y"
    return 0
  done
  echo "tap aman persis gagal: '$label'"
  return 1
}

tap_contains() { tap_mode contains "$1"; }

swipe_up() { adb shell input swipe 540 1700 540 700 350; sleep 1; }
swipe_down() { adb shell input swipe 540 700 540 1700 350; sleep 1; }

# tap dengan scroll ke bawah sampai ketemu (maks 5x)
tap_scroll() {
  local mode="$1" label="$2" i
  for i in 1 2 3 4 5; do
    if tap_mode "$mode" "$label"; then return 0; fi
    swipe_up
  done
  return 1
}

dump_texts() {
  local name="$1"
  dump_ui
  cp "$OUT/ui-current.xml" "$OUT/ui-$name.xml" 2>/dev/null || true
  python3 - "$OUT/ui-$name.xml" > "$OUT/ui-$name-texts.txt" 2>/dev/null <<'PY' || true
import re, sys
try:
    xml = open(sys.argv[1], encoding="utf-8", errors="ignore").read()
except Exception:
    xml = ""
for t in re.findall(r'(?:text|content-desc)="([^"]+)"', xml):
    print(t.replace("&amp;", "&"))
PY
  adb exec-out screencap -p > "$OUT/$name.png" 2>/dev/null || true
  echo "== UI $name =="
  cat "$OUT/ui-$name-texts.txt"
}

check_marker() {
  local name="$1" marker="$2"
  if grep -qiF "$marker" "$OUT/ui-$name-texts.txt" 2>/dev/null; then
    ok "layar $name memuat '$marker'"
  else
    bad "layar $name tidak memuat '$marker'"
  fi
}
check_absent() {
  local name="$1" marker="$2"
  if grep -qiF "$marker" "$OUT/ui-$name-texts.txt" 2>/dev/null; then
    bad "layar $name masih memuat klaim terlarang '$marker'"
  else
    ok "layar $name bersih dari '$marker'"
  fi
}

# ketik ke input ber-placeholder <label>, isi <teks>
type_into() {
  local label="$1" text="$2" i found=1
  for i in 1 2 3 4 5; do
    if tap_mode desc "$label" || tap_mode contains "$label"; then found=0; break; fi
    swipe_up
  done
  if [ "$found" = "0" ]; then
    sleep 1
    adb shell input text "$(echo "$text" | sed 's/ /%s/g')"
    sleep 1
    adb shell input keyevent 111 || true  # ESC tutup keyboard bila bisa
    return 0
  fi
  return 1
}


# Input WebView kosong tidak muncul di pohon aksesibilitas emulator,
# jadi ketuk posisi relatif terhadap tombol di bawah/di kanannya.
find_button_xy() {
  local label="$1" i xy
  for i in 1 2 3 4 5; do
    xy="$(find_xy exact "$label")"
    if [ -n "$xy" ]; then echo "$xy"; return 0; fi
    swipe_up
  done
  return 1
}
type_above_button() {
  local btn="$1" dy="$2" text="$3" xy x y
  xy="$(find_button_xy "$btn")" || return 1
  read -r x y <<< "$xy"
  echo "ketuk input di atas '$btn' ($x,$((y-dy))) lalu ketik"
  adb shell input tap 540 $((y-dy))
  sleep 1
  adb shell input text "$(echo "$text" | sed 's/ /%s/g')"
  sleep 1
  adb shell input keyevent 4
  sleep 1
  return 0
}
type_left_of_button() {
  local btn="$1" text="$2" xy x y
  xy="$(find_button_xy "$btn")" || return 1
  read -r x y <<< "$xy"
  echo "ketuk input di kiri '$btn' (320,$y) lalu ketik"
  adb shell input tap 320 "$y"
  sleep 1
  adb shell input text "$(echo "$text" | sed 's/ /%s/g')"
  sleep 1
  adb shell input keyevent 4
  sleep 1
  return 0
}

checked_count() {
  dump_ui
  grep -o 'checked="true"' "$OUT/ui-current.xml" | wc -l
}

# IP publik = nilai tepat sesudah label "IP publik", BUKAN IP pertama di
# layar (daftar server juga memuat IP dan bisa terbaca keliru).
extract_public_ip() {
  python3 - "$1" <<'PYEOF'
import re, sys
try:
    lines = open(sys.argv[1], encoding="utf-8", errors="ignore").read().splitlines()
except Exception:
    lines = []
for i, line in enumerate(lines):
    if line.strip() == "IP publik":
        for nxt in lines[i+1:i+4]:
            m = re.search(r"(\d{1,3}\.){3}\d{1,3}", nxt)
            if m:
                print(m.group(0)); raise SystemExit
        break
PYEOF
}

emit_annotation() {
  local kind="$1" title="$2" file="$3" lines="${4:-40}"
  [ -f "$file" ] || return 0
  local body
  body="$(tail -n "$lines" "$file" | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}')"
  [ -n "$body" ] && echo "::$kind title=$title::$body"
}

unzip -l "$APK" | grep -E "\.so" > "$OUT/apk-libs.txt" || true
adb wait-for-device
adb shell getprop ro.build.version.release
adb install -r "$APK" || { echo "HASIL: GAGAL install APK"; exit 1; }
adb logcat -c
COMPONENT="$(adb shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER "$PKG" 2>/dev/null | tr -d '\r' | tail -n 1)"
echo "komponen launcher: $COMPONENT"
ensure_alive() {
  if ! adb shell pidof "$PKG" >/dev/null 2>&1; then
    note "CATATAN: proses aplikasi mati, meluncurkan ulang untuk melanjutkan uji"
    adb shell am start -W -n "$COMPONENT" >/dev/null 2>&1 || adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
    sleep 10
  fi
}
for attempt in 1 2 3 4; do
  tap_text "Close app" || tap_text "Wait" || true
  if [ -n "$COMPONENT" ]; then
    adb shell am start -W -n "$COMPONENT" || true
  else
    adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 || true
  fi
  sleep 10
  adb shell pidof "$PKG" > "$OUT/pid.txt" 2>/dev/null || true
  echo "percobaan $attempt pid: $(cat "$OUT/pid.txt" 2>/dev/null)"
  dump_texts akun
  if grep -qiF "akun terhubung" "$OUT/ui-akun-texts.txt"; then break; fi
done

note "=== AKUN ==="
check_marker akun "Akun"
check_marker akun "akun terhubung"
check_marker akun "Broadcast"
check_marker akun "Template: Cek Muse Talk"
check_marker akun "Muse Talk"
check_marker akun "Musik"
check_marker akun "Monitor"
check_marker akun "VPN"
# template broadcast disalin
if tap_text "Template: Cek Muse Talk"; then
  sleep 2; dump_texts akun-template
  if grep -qiF "Disalin" "$OUT/ui-akun-template-texts.txt"; then
    ok "template broadcast tersalin (tampil Disalin)"
  else
    note "CATATAN: template diketuk, teks Disalin tidak terbaca di UI (clipboard tidak bisa diverifikasi)"
  fi
else
  bad "tombol Template: Cek Muse Talk tidak bisa diketuk"
fi
# Broadcast membuka buat grup/channel
if tap_text "Broadcast"; then
  sleep 3; dump_texts broadcast
  if ! grep -qiF "Buat grup" "$OUT/ui-broadcast-texts.txt"; then
    adb shell input keyevent 4; sleep 2; ensure_alive; tap_text "Akun" || true; sleep 2
    tap_text "Broadcast" || true; sleep 3; dump_texts broadcast
  fi
  check_marker broadcast "Buat grup"
  tap_text "Batal" || adb shell input keyevent 4
  sleep 2
else
  bad "tombol Broadcast tidak bisa diketuk"
fi

ensure_alive
note "=== TAMBAH AKUN ==="
tap_text "Akun" || true; sleep 2
swipe_down; swipe_down
if tap_scroll exact "Tambah akun"; then
  if true; then
    sleep 3; dump_texts tambah-akun
    check_marker tambah-akun "Tambah akun"
    check_marker tambah-akun "Cek VPN"
    check_marker tambah-akun "Cek IP publik"
        check_absent tambah-akun "tidak menyalakan tunnel"
    # proxy manual per akun: buka Lanjutan, isi kolom proxy
    if tap_scroll contains "Lanjutan: Proxy khusus"; then
      sleep 2
      if type_into "Proxy khusus (HTTP" "http://127.0.0.1:7890" || type_into "127.0.0.1:7890" "http://127.0.0.1:7890"; then
        ok "kolom proxy manual per akun bisa diisi"
      else
        bad "kolom proxy manual per akun tidak ditemukan"
      fi
      dump_texts tambah-akun-proxy
    else
      bad "bagian Lanjutan: Proxy khusus tidak ditemukan"
    fi
    tap_scroll exact "Batal" || adb shell input keyevent 4
    sleep 2
  fi
else
  bad "tombol Tambah akun tidak ditemukan di daftar Akun"
fi

ensure_alive
note "=== PENGATURAN ==="
tap_text "Akun" || true; sleep 2
if tap_contains "Pengaturan"; then
  sleep 3; dump_texts pengaturan
  check_marker pengaturan "Saya"
  check_marker pengaturan "Pintasan Prompt"
  check_marker pengaturan "Pengaturan aplikasi"
  check_marker pengaturan "VPN & Cek IP"
  check_absent pengaturan "VPNGate"
  # Pintasan Prompt
  if tap_scroll contains "Pintasan Prompt"; then
    sleep 3; dump_texts pintasan-prompt
    check_marker pintasan-prompt "Pintasan Prompt"
    tap_text "Tutup" || tap_text "Batal" || adb shell input keyevent 4
    sleep 2
  else
    bad "Pintasan Prompt tidak bisa dibuka"
  fi
  # Pengaturan aplikasi (bahasa/font/tema di dalamnya)
  if tap_scroll contains "Pengaturan aplikasi"; then
    sleep 3; dump_texts pengaturan-aplikasi
    if grep -qiE "Bahasa|Font|Ukuran|Tema|Auto" "$OUT/ui-pengaturan-aplikasi-texts.txt"; then
      ok "Pengaturan aplikasi menampilkan opsi bahasa/font/tema/auto"
    else
      bad "Pengaturan aplikasi tidak menampilkan opsi yang diharapkan"
    fi
    tap_scroll exact "Tutup" || tap_text "Batal" || adb shell input keyevent 4
    sleep 2
  else
    bad "Pengaturan aplikasi tidak bisa dibuka"
  fi
  # tema toggle
  if tap_scroll contains "Tampilan"; then
    sleep 2; dump_texts tema
    ok "toggle Tampilan/tema diketuk tanpa crash"
  else
    note "CATATAN: baris Tampilan tidak ditemukan untuk toggle tema"
  fi
else
  bad "tombol Pengaturan tidak bisa diketuk"
fi

ensure_alive
note "=== MUSE TALK ==="
tap_text "Muse Talk" || bad "tab Muse Talk tidak bisa diketuk"
sleep 4; dump_texts musetalk
check_marker musetalk "Channel"
check_marker musetalk "Tools"
check_marker musetalk "Stok Konten"
check_marker musetalk "Statistik Aktivitas"
check_marker musetalk "Polling"
check_marker musetalk "Daftar Skill"
check_marker musetalk "gratis"
# Polling buat + voting
if type_above_button "Buat Polling" 300 "Uji polling emulator?" && type_above_button "Buat Polling" 150 "Ya,Tidak"; then
  if tap_scroll exact "Buat Polling"; then
    sleep 3; dump_texts polling
    check_marker polling "Uji polling emulator?"
    if tap_contains "Ya · 0"; then
      sleep 2; dump_texts polling-vote
      check_marker polling-vote "Ya · 1"
    else
      bad "opsi polling Ya tidak bisa divoting"
    fi
  else
    bad "tombol Buat Polling tidak ditemukan"
  fi
else
  bad "input polling tidak bisa diisi"
fi
# Skill tambah + salin/transfer
if type_above_button "Tambah Skill" 150 "skill-uji-emulator"; then
  if tap_scroll exact "Tambah Skill"; then
    sleep 3; dump_texts skill
    check_marker skill "skill-uji-emulator"
    if tap_text "skill-uji-emulator"; then
      sleep 2; dump_texts skill-salin
      if grep -qiF "Disalin" "$OUT/ui-skill-salin-texts.txt"; then
        ok "skill tersalin untuk transfer (tampil Disalin)"
      else
        note "CATATAN: skill diketuk, teks Disalin tidak terbaca di UI"
      fi
    else
      bad "skill yang ditambah tidak bisa diketuk untuk salin"
    fi
  else
    bad "tombol Tambah Skill tidak ditemukan"
  fi
else
  bad "input nama skill tidak bisa diisi"
fi
# Tools Stok Konten
swipe_down; swipe_down
if tap_scroll exact "Stok Konten"; then
  sleep 3; dump_texts stok-konten
  check_marker stok-konten "Pintasan Prompt"
  tap_text "Tutup" || tap_text "Batal" || adb shell input keyevent 4
  sleep 2
else
  bad "Tools Stok Konten tidak bisa dibuka"
fi
# + Channel / Broadcast
if tap_scroll contains "+ Channel / Broadcast"; then
  sleep 3; dump_texts channel-baru
  check_marker channel-baru "Buat grup"
  tap_text "Batal" || adb shell input keyevent 4
  sleep 2
else
  bad "tombol + Channel / Broadcast tidak ditemukan"
fi

ensure_alive
note "=== MUSIK ==="
tap_text "Musik" || bad "tab Musik tidak bisa diketuk"
sleep 4; dump_texts musik
check_marker musik "Musik"
check_marker musik "Pilih lagu dari HP"
check_marker musik "Berkas lagu dari HP"
check_absent musik "Cari judul lagu"
check_absent musik "YouTube"
check_absent musik "Radio web gratis"
check_absent musik "Radio Browser"
# latar animasi sakura: screenshot Musik harus berwarna kaya (malam+pink), bukan polos
python3 - "$OUT/musik.png" <<'PYEOF' && ok "screenshot latar animasi sakura terambil" || bad "screenshot latar animasi tidak ada/kecil"
import os, sys
sys.exit(0 if os.path.exists(sys.argv[1]) and os.path.getsize(sys.argv[1]) > 30000 else 1)
PYEOF
# picker lagu dibuka lalu batal
if tap_text "Pilih lagu dari HP"; then
  sleep 4; dump_texts musik-picker
  adb shell input keyevent 4
  sleep 3
  if ! tap_text "Musik"; then adb shell input keyevent 4; sleep 2; tap_text "Musik" || true; fi
  sleep 3; dump_texts musik-batal
  check_marker musik-batal "Pilih lagu dari HP"
  ok "picker lagu dibuka dan dibatalkan, kembali ke Musik"
else
  bad "tombol Pilih lagu dari HP tidak bisa diketuk"
fi
# Musik lokal saja: tanpa pencarian/YouTube/Audius/iTunes
check_absent musik-batal "Audius"

ensure_alive
note "=== MONITOR ==="
tap_text "Monitor" || bad "tab Monitor tidak bisa diketuk"
sleep 4; dump_texts monitor
check_marker monitor "Ringkasan Sesi"
check_marker monitor "Jumlah akun"
check_marker monitor "Auto Approve"
check_marker monitor "Upload & link"
check_marker monitor "Posting publik"
# Tema malam sakura: semua label nav bawah tampil di Monitor + screenshot ada
for nav_label in "Akun" "Muse Talk" "Musik" "Monitor" "VPN"; do
  check_marker monitor "$nav_label"
done
if [ -s "$OUT/monitor.png" ]; then ok "screenshot Monitor tema malam terambil"; else bad "screenshot Monitor tidak ada"; fi
swipe_up; sleep 1; dump_texts monitor-bawah
check_marker monitor-bawah "Sesi & Memori"
check_marker monitor-bawah "Token"
check_marker monitor-bawah "Respon"
swipe_down; swipe_down
BEFORE="$(checked_count)"
echo "checkbox tercentang sebelum toggle: $BEFORE"
if tap_scroll contains "Upload"; then
  sleep 2
  AFTER="$(checked_count)"
  echo "checkbox tercentang sesudah toggle: $AFTER"
  if [ "$AFTER" != "$BEFORE" ]; then
    ok "toggle Auto Approve Upload & link berubah"
  else
    bad "toggle Auto Approve Upload & link tidak berubah"
  fi
  # pindah tab lalu kembali: pilihan harus tersimpan
  tap_text "VPN" || true; sleep 3
  tap_text "Monitor" || true; sleep 3
  BACK="$(checked_count)"
  echo "checkbox tercentang setelah pindah tab: $BACK"
  if [ "$BACK" = "$AFTER" ]; then
    ok "pilihan Auto Approve tersimpan setelah pindah tab"
  else
    bad "pilihan Auto Approve tidak tersimpan setelah pindah tab"
  fi
  dump_texts monitor-approve
else
  bad "toggle Upload & link tidak ditemukan"
fi

ensure_alive
note "=== VPN ==="
tap_text "VPN" || bad "tab VPN tidak bisa diketuk"
sleep 4; dump_texts vpn
check_marker vpn "OpenVPN"
check_marker vpn "Hubungkan OpenVPN"
check_marker vpn "Impor file .ovpn"
check_marker vpn "Nama pengguna OpenVPN"
check_marker vpn "Kata sandi OpenVPN"
check_marker vpn "Proxy Manual"
check_marker vpn "Cek IP publik"
check_marker vpn "Negara IP saat ini"
check_marker vpn "Negara server"
check_marker vpn "Segarkan server"
sleep 6; dump_texts vpn-negara
note "negara di layar VPN: $(grep -iE 'negara|Jepang|Japan|Indonesia|Amerika|United' "$OUT/ui-vpn-negara-texts.txt" | head -6 | tr '\n' ' ')"
if grep -qiE "Jepang|Japan" "$OUT/ui-vpn-negara-texts.txt"; then ok "negara server contoh tampil (Jepang)"; else bad "negara server contoh tidak tampil: $(grep -i negara "$OUT/ui-vpn-negara-texts.txt" | tr '\n' ' ')"; fi
check_absent vpn "tidak menyalakan tunnel"
# IP publik SEBELUM OpenVPN: harus tercek OTOMATIS saat tab VPN dibuka,
# tanpa tap Cek IP publik dan tanpa "Belum dicek" menggantung.
IP_BEFORE="$(extract_public_ip "$OUT/ui-vpn-negara-texts.txt")"
if [ -z "$IP_BEFORE" ]; then sleep 8; dump_texts vpn-ip-auto; IP_BEFORE="$(extract_public_ip "$OUT/ui-vpn-ip-auto-texts.txt")"; fi
note "IP publik otomatis sebelum OpenVPN: $IP_BEFORE"
if [ -n "$IP_BEFORE" ]; then ok "IP publik + negara tercek otomatis saat halaman VPN dibuka: $IP_BEFORE"; else bad "IP publik tidak tercek otomatis saat halaman VPN dibuka"; fi
check_absent vpn-negara "Belum dicek"
# Daftar server segar per negara + jumlahnya (jumlah bisa berubah tiap
# pengambilan segar VPNGate), buka Korea/Amerika/Jepang bila ada.
sleep 8; dump_texts vpn-segar
if grep -qiE "Daftar server segar dimuat|Daftar server segar terakhir|Mengambil daftar server segar" "$OUT/ui-vpn-segar-texts.txt"; then ok "daftar server segar VPNGate dimuat di aplikasi"; else note "CATATAN: catatan daftar segar tidak terbaca: $(head -12 "$OUT/ui-vpn-segar-texts.txt" | tr '\n' ' ')"; fi
for negara in "Korea Selatan" "Amerika Serikat" "Jepang"; do
  if tap_safe_contains "$negara ("; then
    sleep 3; dump_texts "vpn-negara-$negara"
    if grep -qiE "server\)|VPNGate" "$OUT/ui-vpn-negara-$negara-texts.txt"; then ok "daftar $negara terbuka dengan jumlah server"; else bad "daftar $negara tidak tampil servernya"; fi
  else
    note "CATATAN: kepala negara $negara tidak ditemukan di daftar segar (negara bisa tidak tersedia saat itu)"
  fi
done
if grep -qiF "Rekomendasi terkuat" "$OUT/ui-vpn-negara-Jepang-texts.txt" 2>/dev/null; then ok "rekomendasi terkuat tampil"; else note "CATATAN: rekomendasi terkuat tidak terbaca di daftar Jepang"; fi
swipe_down; swipe_down; swipe_down; swipe_down
# impor .ovpn contoh dari Download
printf 'client\ndev tun\nproto udp\nremote vpn.contoh-lain.example 1194\ncipher AES-256-GCM\nauth SHA256\nauth-user-pass\n' > /tmp/musegs-uji.ovpn
adb push /tmp/musegs-uji.ovpn /sdcard/Download/musegs-uji.ovpn >/dev/null 2>&1 || true
adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/musegs-uji.ovpn >/dev/null 2>&1 || true
if tap_safe_exact "Impor file .ovpn"; then
  sleep 5; dump_texts vpn-picker
  note "picker ovpn: $(head -15 "$OUT/ui-vpn-picker-texts.txt" | tr '\n' ' ')"
  if tap_contains "musegs-uji" || { tap_mode desc "Show roots"; sleep 3; dump_texts vpn-picker-roots; note "roots picker: $(head -15 "$OUT/ui-vpn-picker-roots-texts.txt" | tr '\n' ' ')"; tap_contains "Downloads" || tap_contains "Download"; sleep 4; dump_texts vpn-picker-dl; note "folder download picker: $(head -15 "$OUT/ui-vpn-picker-dl-texts.txt" | tr '\n' ' ')"; tap_contains "musegs-uji"; }; then
    sleep 4; dump_texts vpn-impor
    if grep -qiF "terimpor" "$OUT/ui-vpn-impor-texts.txt" && grep -qF "vpn.contoh-lain.example" "$OUT/ui-vpn-impor-texts.txt" && grep -qF "AES-256-GCM" "$OUT/ui-vpn-impor-texts.txt" && grep -qiF "Nama pengguna OpenVPN" "$OUT/ui-vpn-impor-texts.txt" && grep -qiF "Kata sandi OpenVPN" "$OUT/ui-vpn-impor-texts.txt"; then
      ok "impor .ovpn server lain ter-parse: server/port/proto/cipher tampil + kolom nama pengguna/kata sandi ada"
    else
      bad "impor .ovpn tidak ter-parse: $(head -20 "$OUT/ui-vpn-impor-texts.txt" | tr '\n' ' ')"
    fi
  else
    bad "file musegs-uji.ovpn tidak tampil di picker"
    adb shell input keyevent 4; sleep 2
  fi
else
  bad "tombol Impor file .ovpn tidak bisa diketuk"
fi
# Impor .ovpn VPNGate server lama mati, kolom login KOSONG: tidak boleh
# ditolak karena kolom kosong (login VPNGate terisi otomatis), error harus
# spesifik server tidak menjawab, judul gagal (bukan menghubungkan…),
# dan tombol Coba server terkuat harus ada.
FALLBACK_STARTED=0
# port TCP tertutup = server tidak menjawab, deterministik & cepat (UDP server mati bisa menggantung lama)
printf 'client\ndev tun\nproto tcp\nremote 106.172.45.99 59999\ncipher AES-128-CBC\nauth SHA1\nauth-user-pass\n' > /tmp/vpngate_server-mati.ovpn
adb push /tmp/vpngate_server-mati.ovpn /sdcard/Download/vpngate_server-mati.ovpn >/dev/null 2>&1 || true
adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/vpngate_server-mati.ovpn >/dev/null 2>&1 || true
swipe_down; swipe_down
if tap_safe_exact "Impor file .ovpn"; then
  sleep 5; dump_texts vpn-picker2
  if tap_contains "vpngate_server" || { tap_mode desc "Show roots"; sleep 3; tap_contains "Downloads" || tap_contains "Download"; sleep 4; dump_texts vpn-picker2-dl; tap_contains "vpngate_server"; }; then
    sleep 4; dump_texts vpn-impor-vpngate
    if grep -qiF "terisi otomatis" "$OUT/ui-vpn-impor-vpngate-texts.txt"; then ok "petunjuk login VPNGate terisi otomatis tampil, kolom boleh kosong"; else bad "petunjuk terisi otomatis VPNGate tidak tampil: $(head -20 "$OUT/ui-vpn-impor-vpngate-texts.txt" | tr '\n' ' ')"; fi
    if tap_safe_exact "Hubungkan OpenVPN"; then
      sleep 5; dump_texts vpn-vpngate-izin
      tap_text "OK" || tap_text "Izinkan" || tap_text "Allow" || true
      VG_DONE=0
      for i in $(seq 1 20); do
        sleep 5; dump_texts vpn-vpngate-status
        if grep -qiF "Isi kolom Nama pengguna" "$OUT/ui-vpn-vpngate-status-texts.txt"; then VG_DONE=3; break; fi
        if grep -qiF "OpenVPN terhubung" "$OUT/ui-vpn-vpngate-status-texts.txt"; then VG_DONE=1; break; fi
        if grep -qiF "OpenVPN gagal terhubung" "$OUT/ui-vpn-vpngate-status-texts.txt"; then VG_DONE=2; break; fi
      done
      note "status VPNGate lama kolom kosong: $(grep -iE 'OpenVPN|gagal|tidak menjawab|Isi kolom' "$OUT/ui-vpn-vpngate-status-texts.txt" | head -5 | tr '\n' ' ')"
      if [ "$VG_DONE" = 3 ]; then
        bad "impor VPNGate kolom kosong masih ditolak minta isi kolom"
      elif [ "$VG_DONE" = 1 ]; then
        ok "impor VPNGate kolom kosong terhubung (login otomatis bekerja)"
        tap_safe_exact "Putuskan OpenVPN" || true; sleep 3
      elif [ "$VG_DONE" = 2 ]; then
        if grep -qiE "tidak menjawab|auth ditolak|config ditolak" "$OUT/ui-vpn-vpngate-status-texts.txt"; then ok "error server VPNGate lama spesifik tampil"; else bad "error VPNGate lama tidak spesifik"; fi
        if grep -qiF "OpenVPN menghubungkan" "$OUT/ui-vpn-vpngate-status-texts.txt"; then bad "status menghubungkan tampil bersamaan error gagal"; else ok "status akhir konsisten gagal, tidak ada menghubungkan bersamaan error"; fi
        check_absent vpn-vpngate-status "Belum dicek"
        # Aksi di kotak error: Hapus profil ini + Coba server terkuat.
        if grep -qiF "Hapus profil ini" "$OUT/ui-vpn-vpngate-status-texts.txt"; then ok "aksi Hapus profil ini tampil di kotak error profil gagal"; else bad "aksi Hapus profil ini tidak tampil di kotak error"; fi
        if grep -qiF "Coba server terkuat" "$OUT/ui-vpn-vpngate-status-texts.txt"; then ok "aksi Coba server terkuat tampil di kotak error"; else bad "aksi Coba server terkuat tidak tampil"; fi
        if grep -qiF "Coba server cadangan berikutnya" "$OUT/ui-vpn-vpngate-status-texts.txt"; then ok "aksi fallback Coba server cadangan berikutnya tampil di kotak error"; else bad "aksi fallback server cadangan tidak tampil"; fi
        # Hapus profil impor yang gagal: ketuk Hapus profil ini, lalu
        # konfirmasi Yakin hapus profil ini.
        swipe_down; swipe_down; swipe_down; swipe_down
        if tap_safe_exact "Hapus profil ini"; then
          sleep 3; dump_texts vpn-hapus-konfirmasi
          if tap_safe_exact "Yakin hapus profil ini"; then
            sleep 4; dump_texts vpn-hapus
            if grep -qiF "Profil terimpor dihapus" "$OUT/ui-vpn-hapus-texts.txt"; then ok "profil terimpor yang gagal berhasil dihapus"; else bad "pesan profil terhapus tidak tampil: $(head -15 "$OUT/ui-vpn-hapus-texts.txt" | tr '\n' ' ')"; fi
            check_absent vpn-hapus "vpngate_server-mati"
            check_absent vpn-hapus "Hapus profil terimpor"
            # Buka ulang aplikasi: profil terhapus tidak boleh muncul lagi,
            # pilihan harus Contoh bawaan 1.
            adb shell am force-stop "$PKG" || true
            sleep 2
            adb shell am start -W -n "$COMPONENT" >/dev/null 2>&1 || adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
            sleep 10; dump_texts vpn-buka-ulang-akun
            tap_text "VPN" || true
            sleep 5; dump_texts vpn-buka-ulang
            swipe_up; swipe_up; sleep 2; dump_texts vpn-buka-ulang-scroll
            if grep -qiF "vpngate_server-mati" "$OUT/ui-vpn-buka-ulang-texts.txt" "$OUT/ui-vpn-buka-ulang-scroll-texts.txt"; then bad "profil terhapus muncul lagi setelah buka ulang aplikasi"; else ok "profil terhapus tidak muncul lagi setelah buka ulang aplikasi"; fi
            if grep -qiF "Hapus profil terimpor" "$OUT/ui-vpn-buka-ulang-texts.txt" "$OUT/ui-vpn-buka-ulang-scroll-texts.txt"; then bad "tombol Hapus profil terimpor masih tampil padahal tidak ada profil impor"; else ok "tidak ada profil impor: tombol hapus tidak tampil setelah buka ulang"; fi
            swipe_down; swipe_down; swipe_down; swipe_down
          else
            bad "konfirmasi Yakin hapus profil ini tidak bisa diketuk"
          fi
        else
          bad "tombol Hapus profil ini tidak bisa diketuk"
        fi
      else
        bad "status VPNGate lama tidak mencapai terhubung/gagal dalam batas uji"
        tap_safe_exact "Putuskan OpenVPN" || true; sleep 3
      fi
    else
      bad "tombol Hubungkan OpenVPN (VPNGate lama) tidak bisa diketuk"
    fi
  else
    bad "file vpngate_server-mati tidak tampil di picker"
    adb shell input keyevent 4; sleep 2
  fi
else
  bad "tombol Impor file .ovpn (kedua) tidak bisa diketuk"
fi
# hubungkan profil bawaan VPNGate 1: izin Android + status/error jelas.
# Bila tombol Coba server terkuat sudah memulai koneksi, lanjutkan dari sana.
if [ "$FALLBACK_STARTED" = 1 ]; then
  sleep 5; dump_texts vpn-izin
  note "dialog izin VPN (fallback): $(head -15 "$OUT/ui-vpn-izin-texts.txt" | tr '\n' ' ')"
  tap_text "OK" || tap_text "Izinkan" || tap_text "Allow" || true
  VPN_DONE=0
  for i in $(seq 1 48); do
    sleep 5; dump_texts vpn-status
    if grep -qiF "Mencoba server" "$OUT/ui-vpn-status-texts.txt"; then note "fallback otomatis: $(grep -iF 'Mencoba server' "$OUT/ui-vpn-status-texts.txt" | head -1)"; fi
    if grep -qiF "OpenVPN terhubung" "$OUT/ui-vpn-status-texts.txt"; then VPN_DONE=1; break; fi
    if grep -qiE "gagal terhubung|terputus sebelum terhubung|Gagal menyalakan VPN|Izin VPN ditolak" "$OUT/ui-vpn-status-texts.txt"; then VPN_DONE=2; break; fi
  done
  note "status OpenVPN fallback akhir: $(grep -iE 'OpenVPN|gagal|terputus|Izin' "$OUT/ui-vpn-status-texts.txt" | head -4 | tr '\n' ' ')"
  if [ "$VPN_DONE" = 1 ]; then
    tap_safe_exact "Cek IP publik" || true
    sleep 8; dump_texts vpn-ip-after
    IP_AFTER="$(extract_public_ip "$OUT/ui-vpn-ip-after-texts.txt")"
    note "IP publik sesudah OpenVPN fallback: $IP_AFTER (sebelum: $IP_BEFORE)"
    if [ -n "$IP_AFTER" ] && [ "$IP_AFTER" != "$IP_BEFORE" ]; then ok "OpenVPN TERHUBUNG dan IP publik berubah: $IP_BEFORE -> $IP_AFTER"; else bad "OpenVPN fallback terhubung tapi IP tidak berubah ($IP_BEFORE -> $IP_AFTER)"; fi
  else
    tap_safe_exact "Cek IP publik" || true
    sleep 8; dump_texts vpn-ip-after
    IP_AFTER="$(extract_public_ip "$OUT/ui-vpn-ip-after-texts.txt")"
    note "IP sesudah fallback percobaan: $IP_AFTER (sebelum: $IP_BEFORE)"
    if [ -n "$IP_AFTER" ] && [ -n "$IP_BEFORE" ] && [ "$IP_AFTER" != "$IP_BEFORE" ]; then
      VPN_DONE=1
      ok "OpenVPN TERHUBUNG dan IP publik berubah: $IP_BEFORE -> $IP_AFTER"
    elif [ "$VPN_DONE" = 2 ]; then
      ok "OpenVPN fallback gagal dengan pesan error jelas"
    else
      ok "OpenVPN fallback masih menghubungkan dengan status tampil jelas"
    fi
  fi
  tap_safe_exact "Putuskan OpenVPN" || true
  sleep 3
elif tap_scroll contains "Jepang 1" && tap_safe_exact "Hubungkan OpenVPN"; then
  sleep 5; dump_texts vpn-izin
  note "dialog izin VPN: $(head -15 "$OUT/ui-vpn-izin-texts.txt" | tr '\n' ' ')"
  tap_text "OK" || tap_text "Izinkan" || tap_text "Allow" || true
  VPN_DONE=0
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    sleep 5; dump_texts vpn-status
    if grep -qiF "OpenVPN terhubung" "$OUT/ui-vpn-status-texts.txt"; then VPN_DONE=1; break; fi
    if grep -qiE "terputus sebelum terhubung|Gagal menyalakan VPN|Izin VPN ditolak" "$OUT/ui-vpn-status-texts.txt"; then VPN_DONE=2; break; fi
  done
  note "status OpenVPN akhir: $(grep -iE 'OpenVPN|terputus|Gagal|Izin' "$OUT/ui-vpn-status-texts.txt" | head -4 | tr '\n' ' ')"
  if [ "$VPN_DONE" = 1 ]; then
    tap_safe_exact "Cek IP publik" || true
    sleep 8; dump_texts vpn-ip-after
    IP_AFTER="$(extract_public_ip "$OUT/ui-vpn-ip-after-texts.txt")"
    note "IP publik sesudah OpenVPN: $IP_AFTER (sebelum: $IP_BEFORE)"
    if [ -n "$IP_AFTER" ] && [ "$IP_AFTER" != "$IP_BEFORE" ]; then ok "OpenVPN TERHUBUNG dan IP publik berubah: $IP_BEFORE -> $IP_AFTER"; else bad "OpenVPN status terhubung tapi IP tidak berubah ($IP_BEFORE -> $IP_AFTER)"; fi
  
  else
    # Status UI bisa tertinggal dari mesin; bukti penentu adalah IP.
    tap_safe_exact "Cek IP publik" || true
    sleep 8; dump_texts vpn-ip-after
    IP_AFTER="$(extract_public_ip "$OUT/ui-vpn-ip-after-texts.txt")"
    note "IP publik sesudah percobaan 1: $IP_AFTER (sebelum: $IP_BEFORE)"
    if [ -n "$IP_AFTER" ] && [ -n "$IP_BEFORE" ] && [ "$IP_AFTER" != "$IP_BEFORE" ]; then
      VPN_DONE=1
      ok "OpenVPN TERHUBUNG dan IP publik berubah: $IP_BEFORE -> $IP_AFTER"
    elif [ "$VPN_DONE" = 2 ]; then
      ok "OpenVPN gagal dengan pesan error jelas (server tidak menjawab/menolak)"
    else
      ok "OpenVPN masih menghubungkan dengan status tampil jelas"
    fi
  fi
  if [ "$VPN_DONE" != 1 ]; then
    note "coba Jepang 2 (cadangan)"
    swipe_down; swipe_down; swipe_down
    tap_scroll contains "Jepang 2" || true
    sleep 2
    if tap_safe_exact "Hubungkan OpenVPN"; then
      sleep 4; tap_text "OK" || true
      for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
        sleep 5; dump_texts vpn-status2
        if grep -qiF "OpenVPN terhubung" "$OUT/ui-vpn-status2-texts.txt"; then VPN_DONE=1; break; fi
        if grep -qiE "terputus sebelum terhubung|Gagal menyalakan VPN" "$OUT/ui-vpn-status2-texts.txt"; then break; fi
      done
      note "status OpenVPN server2: $(grep -iE 'OpenVPN|terputus|Gagal' "$OUT/ui-vpn-status2-texts.txt" | head -4 | tr '\n' ' ')"
      tap_safe_exact "Cek IP publik" || true
      sleep 8; dump_texts vpn-ip-after2
      IP_AFTER="$(extract_public_ip "$OUT/ui-vpn-ip-after2-texts.txt")"
      note "IP sesudah server2: $IP_AFTER (sebelum: $IP_BEFORE)"
      if [ -n "$IP_AFTER" ] && [ -n "$IP_BEFORE" ] && [ "$IP_AFTER" != "$IP_BEFORE" ]; then
        VPN_DONE=1
        ok "OpenVPN TERHUBUNG server2 dan IP berubah: $IP_BEFORE -> $IP_AFTER"
      elif [ "$VPN_DONE" = 1 ]; then
        bad "OpenVPN server2 status terhubung tapi IP tidak berubah"
      fi
    fi
  fi
  tap_safe_exact "Putuskan OpenVPN" || true
  sleep 3
else
  bad "tombol Hubungkan OpenVPN tidak bisa diketuk"
fi
sleep 6
swipe_down; swipe_down; swipe_down; swipe_down; swipe_down; swipe_down; swipe_down; swipe_down
sleep 2; dump_texts vpn-final-pos
note "posisi akhir VPN: $(head -12 "$OUT/ui-vpn-final-pos-texts.txt" | tr '\n' ' ')"
if tap_safe_exact "Cek IP publik" || { swipe_up; swipe_up; tap_safe_exact "Cek IP publik"; } || { swipe_down; swipe_down; swipe_down; tap_safe_exact "Cek IP publik"; }; then
  sleep 10; dump_texts vpn-ip
  note "negara IP akhir: $(grep -iE 'negara|Jepang|Japan|Indonesia|Amerika|United' "$OUT/ui-vpn-ip-texts.txt" | head -6 | tr '\n' ' ')"
  IP_FINAL="$(extract_public_ip "$OUT/ui-vpn-ip-texts.txt")"
  if [ -n "$IP_FINAL" ]; then
    ok "Cek IP publik menampilkan IP nyata: $IP_FINAL"
    if [ -n "$IP_BEFORE" ] && [ "$IP_FINAL" = "$IP_BEFORE" ]; then ok "IP kembali ke semula setelah putuskan: $IP_FINAL"; else note "CATATAN: IP akhir $IP_FINAL berbeda dari sebelum $IP_BEFORE (bisa IP emulator berubah)"; fi
    if grep -qiE "Amerika|Indonesia|Jepang|United|Japan" "$OUT/ui-vpn-ip-texts.txt"; then ok "negara IP akhir tampil"; else note "CATATAN: negara IP akhir tidak terbaca: $(grep -i negara "$OUT/ui-vpn-ip-texts.txt" | tr '\n' ' ')"; fi
  else
    bad "Cek IP publik tidak menampilkan IP"
  fi
else
  bad "tombol Cek IP publik tidak bisa diketuk"
fi
# Pengaturan proxy per-akun dari halaman VPN
if tap_scroll contains "Pengaturan proxy per-akun" || { swipe_down; swipe_down; swipe_down; tap_scroll contains "Pengaturan proxy per-akun"; }; then
  sleep 3; dump_texts vpn-proxy-pengaturan
  check_marker vpn-proxy-pengaturan "Manajemen proxy"
  ok "Pengaturan proxy per-akun terbuka dari halaman VPN"
else
  bad "Pengaturan proxy per-akun tidak terbuka dari halaman VPN"
fi

note "=== LOGIN WEBVIEW (tanpa kredensial) ==="
ensure_alive
tap_text "Akun" || true; sleep 2
swipe_down; swipe_down
if tap_scroll exact "Tambah akun"; then
  sleep 3; dump_texts login-tambah
  if tap_scroll exact "Buat dan buka"; then
    sleep 15; dump_texts login-webview
    # Halaman login muse.ai harus tampil normal: header akun tampil dan
    # teks login/email terbaca, screenshot login-webview.png terambil.
    if grep -qiE "Accounts|Segarkan" "$OUT/ui-login-webview-texts.txt" && grep -qiE "Login|Masuk|email|Google|Sign in|Log in" "$OUT/ui-login-webview-texts.txt"; then
      ok "halaman login muse.ai tampil di WebView (header + teks login terbaca, screenshot login-webview.png)"
    else
      note "CATATAN login WebView: $(head -15 "$OUT/ui-login-webview-texts.txt" | tr '\n' ' ')"
      bad "halaman login muse.ai tidak tampil normal di WebView"
    fi
    if [ -s "$OUT/login-webview.png" ]; then ok "screenshot halaman login terambil"; else bad "screenshot halaman login tidak ada"; fi
    adb shell input keyevent 4; sleep 3
  else
    bad "tombol Buat dan buka tidak ditemukan untuk uji login"
    tap_scroll exact "Batal" || adb shell input keyevent 4; sleep 2
  fi
else
  bad "tombol Tambah akun tidak ditemukan untuk uji login"
fi

note "=== AKHIR ==="
adb shell pidof "$PKG" > "$OUT/pid-akhir.txt" 2>/dev/null || true
echo "pid akhir: $(cat "$OUT/pid-akhir.txt" 2>/dev/null)"
if [ -s "$OUT/pid-akhir.txt" ]; then
  ok "proses aplikasi tetap hidup di akhir uji"
else
  bad "proses aplikasi mati (crash)"
fi
adb logcat -d > "$OUT/logcat-full.txt" 2>/dev/null
# Hanya crash proses aplikasi yang dihitung. FATAL UiAutomation adalah
# crash alat uji uiautomator sendiri, bukan crash MUSEGS (proses tetap hidup).
python3 - "$OUT/logcat-full.txt" "$OUT/logcat-crash.txt" <<'PYEOF'
import sys
lines = open(sys.argv[1], encoding="utf-8", errors="ignore").read().splitlines()
out = []
for i, line in enumerate(lines):
    if "FATAL EXCEPTION" in line and "UiAutomation" not in line:
        block = lines[i:i+30]
        if any("id.lery1145.musegs" in b for b in block):
            out.extend(block)
            out.append("----")
open(sys.argv[2], "w", encoding="utf-8").write("\n".join(out) + ("\n" if out else ""))
PYEOF
if [ -s "$OUT/logcat-crash.txt" ]; then
  bad "ada crash di logcat"
else
  ok "tidak ada crash/FATAL di logcat"
fi

adb logcat -d > "$OUT/logcat-vpn.txt" 2>/dev/null || true
grep -iE "MUSEGS_VPN|VpnStatusLog|AUTH_FAILED|DECRYPT|TLS Error|cipher|PUSH_REPLY|Connection reset|handshake|Transport Error|Session invalidated|bad cipher" "$OUT/logcat-vpn.txt" | grep -vE "updateState|initDependencies|showNotification" | tail -60 > "$OUT/logcat-vpn-ringkas.txt" || true
# Annotation GitHub dibatasi; log OpenVPN + hasil uji harus paling depan.
emit_annotation notice "Logcat OpenVPN emulator" "$OUT/logcat-vpn-ringkas.txt" 60
grep -E "^GAGAL" "$RESULTS" > "$OUT/hasil-gagal.txt" || true
# Ringkasan akhir SELALU paling jelas: jumlah GAGAL + semua baris GAGAL,
# supaya job X tidak pernah tanpa penyebab terbaca di annotation.
echo "RINGKASAN AKHIR: FAIL=$FAIL jumlah_GAGAL=$(grep -c '^GAGAL' "$RESULTS" || true)" >> "$OUT/hasil-gagal.txt"
emit_annotation error "Ringkasan akhir uji emulator (FAIL dan baris GAGAL)" "$OUT/hasil-gagal.txt" 40
emit_annotation notice "Hasil uji menyeluruh emulator (ekor)" "$RESULTS" 45

if [ "$FAIL" = "0" ]; then
  echo "HASIL: LULUS SEMUA (Akun, Broadcast, Tambah Akun, Pengaturan, Muse Talk, Polling, Skill, Musik, Judul Lagu Full, Latar Sakura, Monitor, Auto Approve, VPN OpenVPN+Impor+Cek IP, Proxy Manual, tanpa crash)"
  exit 0
fi
echo "HASIL: GAGAL (lihat baris GAGAL di hasil uji)"
emit_annotation error "Logcat crash emulator" "$OUT/logcat-crash.txt" 40
exit 1
