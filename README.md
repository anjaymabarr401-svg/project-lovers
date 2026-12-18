# Lovers Style

Couple tracker **dengan izin berdua**. Semua fitur lokasi, baterai, kecepatan,
kamera, SOS, geofence dijalankan dengan persetujuan eksplisit dari kedua
pengguna. Kamera hanya menyala setelah pemilik HP menekan "Izinkan" di dialog
in-app. Lokasi dibagikan selama pairing aktif dan bisa diputus kapan saja dari
Profil → Putuskan Pairing.

## Fitur

- Peta 3D (MapLibre GL, tilt + 3D building, tanpa API key)
- Status pasangan: lokasi, baterai, charging, online
- Deteksi aktivitas: diam / jalan kaki / motor / mobil + km/j real-time
- Jarak & ETA ke pasangan
- Tegur ngebut → notifikasi full-screen + suara TTS + getar di HP pasangan
  dengan format: `WOY KATA <USERNAME> JANGAN NGEBUT-NGEBUT BAWA NYA`
- Live Check-in kamera (VIP): pasangan minta → pemilik HP izinkan → foto
  terkirim lewat storage
- Geofence: notif kalau pasangan sampai / keluar area
- Baterai low alert (default < 15%)
- SOS: kirim lokasi darurat + alarm ke pasangan
- Profil: foto + nama tampilan (dipakai di teguran)
- Trial VIP 1 jam otomatis saat pertama kali pairing

## Yang perlu disiapkan

1. **Akun Supabase** (gratis) → buat project baru.
2. Ambil **URL** + **anon key** dari Settings → API.
3. Buka **SQL Editor**, paste isi `supabase_schema.sql`, klik **Run**.
4. Masuk **Authentication → Providers → Anonymous Sign-Ins**, aktifkan.
5. Edit `lib/config.dart`:
   ```dart
   static const String supabaseUrl = 'https://xxx.supabase.co';
   static const String supabaseAnonKey = 'eyJ...';
