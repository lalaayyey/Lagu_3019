# Katalog Lagu 3019

Aplikasi katalog lagu berbasis Flutter yang mengambil data dari **iTunes Search API**, dilengkapi penyimpanan favorit lokal (SQLite), mode offline cache, pengaturan persisten (SharedPreferences), animasi Hero, serta tampilan responsif list/grid.

## Identitas Proyek

- **Nama Proyek:** `katalog_lagu_3019`
- **Nama Aplikasi:** `Katalog Lagu 3019`
- **Application ID:** `dev.appmob.adila.katalog_lagu_3019`
- **NIM:** `2411533019`
- **Mata Kuliah:** Aplikasi Mobile (DIF61144) & Praktikum Aplikasi Mobile (DIF61145)

## Fitur Utama

- **Pencarian Lagu Real-Time (Debounce 450 ms):** pencarian default `"pop indonesia"` dengan saran kata kunci saat hasil kosong dan tombol bersihkan input.
- **Tata Letak Responsif:** otomatis menggunakan `ListView.builder` pada layar sempit dan `GridView.builder` pada layar lebar (`>= 720 px`) melalui `LayoutBuilder`.
- **Halaman Detail Lagu:** sampul resolusi tinggi (`600x600bb`) dengan animasi `Hero`, info genre, tahun rilis, durasi, album, ID iTunes, serta tombol simpan/hapus favorit beranimasi (`AnimatedSwitcher`).
- **Favorit Lokal (SQLite):** simpan, tampilkan, dan hapus favorit dengan gestur swipe-to-delete (`Dismissible`) + `SnackBar` **Batalkan** (undo), badge jumlah favorit di AppBar, dan long-press bottom sheet.
- **Mode Offline & Cache:** hasil pencarian terakhir disimpan di tabel `cached_songs` SQLite; saat koneksi terputus, aplikasi menampilkan cache beserta banner offline atau tampilan error dengan tombol **Coba Lagi**.
- **Pengaturan Persisten (SharedPreferences):** negara toko iTunes (`ID`, `US`, `GB`, `JP`, `MY`), jumlah lagu per pencarian (`15`, `20`, `30`, `50`, `100`), dan tema (`Sistem`, `Terang`, `Gelap`).
- **Tampilan & Tipografi:** Material 3 dengan tema warna ungu (`#6C3BF4`), ikon aplikasi & logo lokal (`assets/logo.png`), serta font kustom **Poppins**.

## Arsitektur & Struktur Folder

Alur data: `Widget (pages/widgets)` → `Provider (ChangeNotifier)` → `Service (HTTP / SQLite / SharedPreferences)`

```text
lib/
├── main.dart                  # Inisialisasi DB, Settings, MultiProvider, MaterialApp
├── models/
│   └── song.dart              # Model Song & SearchResult (fromJson, toDbMap, fromDbMap)
├── pages/
│   ├── home_page.dart         # Halaman pencarian, list/grid responsif, pull-to-refresh
│   ├── detail_page.dart       # Halaman detail lagu + animasi Hero
│   ├── favorites_page.dart    # Daftar lagu favorit + swipe-to-delete
│   └── settings_page.dart     # Pengaturan negara, jumlah hasil, tema, info aplikasi
├── providers/
│   ├── song_provider.dart     # State pencarian, cache fallback, guard race condition
│   ├── favorites_provider.dart# State favorit dengan optimistic update
│   └── settings_provider.dart # State pengaturan & tema
├── services/
│   ├── itunes_service.dart    # Client REST API iTunes Search (GET + timeout 12 detik)
│   ├── database_service.dart  # SQLite (katalog_lagu_3019.db: favorites, cached_songs)
│   └── settings_service.dart  # Wrapper SharedPreferences
├── theme/
│   └── app_theme.dart         # Konfigurasi ThemeData & font Poppins
├── utils/
│   └── song_actions.dart      # Transisi halaman kustom & bottom sheet aksi lagu
└── widgets/
    ├── song_artwork.dart      # Image.network dengan loadingBuilder & errorBuilder
    ├── song_card.dart         # Kartu lagu untuk tampilan grid
    ├── song_tile.dart         # Item lagu untuk tampilan list
    └── state_views.dart       # LoadingView, EmptyView, ErrorView, CacheBanner
```

## Sumber Data (REST API)

- **Endpoint:** `GET https://itunes.apple.com/search`
- **Query Parameter:** `term`, `country`, `media=music`, `entity=song`, `limit`
- **Penanganan Error:** timeout 12 detik (`TimeoutException`), pemeriksaan `statusCode == 200`, koneksi terputus (`SocketException` / `http.ClientException`), dan format respons tidak valid (`FormatException`) seluruhnya dipetakan ke `ItunesApiException` berbahasa Indonesia.

## Menjalankan Proyek

```bash
flutter pub get
flutter run
```

## Analisis Statis & Pengujian

```bash
flutter analyze
flutter test
```

## Build APK Rilis

Siapkan `android/key.properties` dan file keystore `.jks` lokal (keduanya di-ignore oleh Git), lalu jalankan:

```bash
flutter build apk --release
```
