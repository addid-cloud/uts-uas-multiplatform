<a id="atas"></a>

<div align="center">

<img src="docs/assets/banner.svg" alt="Catatan Harian — Ruang kecil untuk ide besar" width="100%" />

# Catatan Harian (Versi UAS Multiplatform)

**Tulis ide. Abadikan momen. Simpan lokasi dan cerita secara lokal.**

Aplikasi catatan lokal berbasis Flutter dengan kamera, galeri foto, lokasi GPS, kategori, sematan, warna kartu, dan mode gelap.

<p>
  <img src="docs/assets/badge-flutter.svg" alt="Flutter 3.47.7" />
  <img src="docs/assets/badge-dart.svg" alt="Dart 3.13.5" />
  <img src="docs/assets/badge-sqlite.svg" alt="SQLite v3 lokal" />
  <img src="docs/assets/badge-tests.svg" alt="24 tes lulus" />
  <img src="docs/assets/badge-version.svg" alt="Versi aplikasi 1.1.0+2" />
</p>

[Tentang aplikasi](#tentang) · [Fitur](#fitur) · [Alur UAS](#alur-uas) · [Galeri](#galeri) · [Teknologi](#teknologi) · [Instalasi & build](#instalasi) · [Pengujian](#pengujian) · [Laporan](#laporan)

</div>

---

<a id="tentang"></a>

## Tentang aplikasi

**Catatan Harian** adalah aplikasi mobile Flutter untuk mencatat ide, materi kuliah, rencana kerja, dan dokumentasi kegiatan sehari-hari secara luring (*offline-first*). Pada pengembangan **Ujian Akhir Semester (UAS)**, aplikasi dilanjutkan dari proyek **UTS** dengan menambahkan fitur yang memanfaatkan **kemampuan perangkat mobile (device capabilities)** secara terintegrasi:

1. **Kamera dan galeri** untuk mengambil atau memilih foto lampiran catatan.
2. **GPS dan peta** untuk menyimpan koordinat lokasi lalu membukanya di Google Maps.
3. **Penyimpanan file lokal** agar foto tetap tersedia setelah aplikasi ditutup.
4. **Notifikasi lokal** setelah catatan berhasil disimpan.
5. **Penanganan izin dan kondisi perangkat**, termasuk izin ditolak, GPS nonaktif, atau perangkat tanpa kamera.

Seluruh fungsi UTS tetap dipertahankan, termasuk pengelolaan data asinkron (`Future`, `async`/`await`, `timeout`) dan dua teknik *data persistence*: **SQLite** (skema v3) untuk data catatan serta **Shared Preferences** untuk preferensi pengguna.

| Ringkasan proyek | Keterangan |
| --- | --- |
| Nama aplikasi | Catatan Harian |
| Nama package Dart | `uts` |
| Versi aplikasi | `1.1.0+2` |
| Framework & Bahasa | Flutter `3.47.7` & Dart `3.13.5` |
| Penyimpanan catatan | SQLite (`catatan.db`, versi skema `3`) |
| Penyimpanan preferensi | Shared Preferences (`dark_mode`, `sort_newest`, `auto_attach_location`) |
| Fitur perangkat (UAS) | Kamera, Galeri, File Lokal, GPS, Google Maps, Notifikasi Lokal |
| Verifikasi | 24 tes lulus, `flutter analyze` bersih, APK debug Android berhasil dibangun |

---

<a id="fitur"></a>

## Fitur Utama (UTS) dan Fitur Tambahan (UAS)

### Fitur utama UTS (dipertahankan)

- **CRUD Catatan**: Tambah, baca, edit, dan hapus catatan dengan validasi input kosong serta konfirmasi dialog sebelum menghapus atau meninggalkan editor yang berubah.
- **Tata Koleksi**: Pencarian *case-insensitive*, filter kategori (**Pribadi**, **Kuliah**, **Kerja**, **Ide**), filter sematan (**Disematkan**), pengurutan waktu terbaru/terlama, dan tampilan Grid/Daftar responsif.
- **Personalisasi & Umpan Balik**: Tema terang/gelap, 4 pilihan warna kartu (**Sage**, **Pasir**, **Langit**, **Rose**), penghitung kata, indikator loading, penanganan error/timeout, dan tombol coba lagi.

### Fitur tambahan UAS (Device Capabilities & Integrasi)

| Fitur baru UAS | Teknologi | Perilaku dan integrasi |
| --- | --- | --- |
| **Ambil Foto dari Kamera** | `image_picker`, `permission_handler`, `path_provider` | Membuka kamera perangkat, meminta izin `CAMERA`, menyalin foto ke `note_photos/` di direktori dokumen aplikasi, dan menyimpan path ke SQLite. |
| **Pilih Foto dari Galeri** | `image_picker`, `permission_handler`, `path_provider` | Memilih gambar dari galeri perangkat, menyalin ke penyimpanan lokal aplikasi, menampilkan pratinjau di editor & kartu beranda, serta membuka pratinjau penuh saat diketuk. |
| **Sematkan Lokasi GPS** | `geolocator` | Memeriksa status layanan GPS dan izin lokasi, membaca `latitude`, `longitude`, dan akurasi (`±meter`), lalu menyimpannya ke SQLite dan menampilkannya pada kartu catatan. |
| **Lihat Lokasi di Peta** | `url_launcher` | Tombol peta pada editor dan kartu catatan membuka koordinat tersimpan di Google Maps. |
| **Notifikasi Catatan Tersimpan** | `flutter_local_notifications` | Menampilkan notifikasi lokal setelah catatan tersimpan; izin diminta saat fitur digunakan dan penolakan izin tidak membatalkan penyimpanan. |
| **Penanganan Permission & Error** | `DeviceCapabilityService` | Menangani izin ditolak sementara (*Coba lagi*), ditolak permanen (*Buka Pengaturan*), layanan GPS nonaktif (*Aktifkan GPS*), perangkat tanpa kamera, dan *timeout*. |
| **Filter Lampiran di Beranda** | `HomeScreen` | Filter chip **Berfoto** dan **Berlokasi** yang dapat digabungkan dengan kata kunci pencarian, kategori, dan status sematan. |
| **Preferensi Otomatis GPS** | `SettingsService` (`SharedPreferences`) | Sakelar **Otomatis sematkan lokasi GPS** di panel Preferensi Aplikasi agar catatan baru otomatis merekam koordinat saat dibuka. |
| **Pembersihan Berkas Lokal** | `DeviceCapabilityService` | Menghapus berkas foto yatim di penyimpanan lokal saat foto diganti, dilepas sebelum disimpan, atau catatan dihapus. |

<a id="alur-uas"></a>

## Alur fitur UAS

```mermaid
flowchart LR
    A[Ambil foto atau pilih dari galeri] --> B[Salin ke folder aplikasi]
    B --> C[Pratinjau lampiran]
    C --> D[Simpan catatan]
    E[Ambil koordinat GPS] --> D
    D --> F[(SQLite: catatan dan metadata)]
    D --> G[Notifikasi lokal]
    B --> H[(File foto lokal)]
    F --> I[Tampilkan pada kartu catatan]
    I --> J[Buka koordinat di Google Maps]
```

Foto disalin ke folder dokumen aplikasi, sedangkan path foto dan koordinat disimpan bersama catatan di SQLite. Notifikasi muncul setelah penyimpanan berhasil; izin notifikasi diminta saat fitur digunakan. Jika izin ditolak, catatan tetap tersimpan.

---

<a id="galeri"></a>

## Galeri tampilan

Screenshot ini dirender dari widget Flutter menggunakan [tools/report_capture_test.dart](tools/report_capture_test.dart). Gambar menunjukkan rancangan dan alur UI; hasil izin kamera/GPS dan notifikasi sistem tetap perlu dicoba pada perangkat Android atau iOS.

<table>
  <tr><th align="center">Beranda (Terang)</th><th align="center">Beranda (Gelap)</th></tr>
  <tr>
    <td align="center"><img src="laporan/screenshots/01_beranda_terang.png" width="250" alt="Beranda terang" /></td>
    <td align="center"><img src="laporan/screenshots/02_beranda_gelap.png" width="250" alt="Beranda gelap" /></td>
  </tr>
  <tr><th align="center">Editor Foto, GPS & Tombol Peta</th><th align="center">Dialog Penanganan Izin</th></tr>
  <tr>
    <td align="center"><img src="laporan/screenshots/03_editor_catatan.png" width="250" alt="Editor dengan foto dan GPS" /></td>
    <td align="center"><img src="laporan/screenshots/09_izin_ditolak_dialog.png" width="250" alt="Dialog izin ditolak" /></td>
  </tr>
  <tr><th align="center">Filter Foto & Lokasi</th><th align="center">Preferensi Aplikasi</th></tr>
  <tr>
    <td align="center"><img src="laporan/screenshots/06_filter_kategori_sematan.png" width="250" alt="Filter lampiran" /></td>
    <td align="center"><img src="laporan/screenshots/10_preferensi_aplikasi.png" width="250" alt="Preferensi aplikasi" /></td>
  </tr>
</table>

Screenshot lainnya tersedia di folder [laporan/screenshots](laporan/screenshots/) dan arsip [Screenshots_Catatan_Harian.zip](laporan/Screenshots_Catatan_Harian.zip).

---

<a id="teknologi"></a>

## Teknologi dan package yang digunakan

| Package / Komponen | Versi pada `pubspec.yaml` | Peran dalam aplikasi |
| --- | --- | --- |
| `flutter` & `cupertino_icons` | SDK & `^1.0.8` | Framework antarmuka Material 3 dan ikon. |
| `sqflite` & `path` | `^2.4.2`, `^1.9.1` | Penyimpanan terstruktur SQLite lokal (`catatan.db`, skema versi 3). |
| `shared_preferences` | `^2.5.5` | Penyimpanan preferensi key-value (`dark_mode`, `sort_newest`, `auto_attach_location`). |
| `image_picker` | `^1.2.4` | Akses kamera dan galeri foto perangkat pada Android/iOS. |
| `geolocator` | `^14.2.0` | Akses layanan lokasi GPS, pemeriksaan status GPS, izin lokasi, dan koordinat. |
| `permission_handler` | `^12.0.1` | Pemeriksaan dan permintaan runtime permission kamera/galeri serta navigasi ke Pengaturan Aplikasi. |
| `path_provider` | `^2.1.7` | Mengakses direktori dokumen aplikasi untuk menyimpan berkas foto secara permanen. |
| `url_launcher` | `^6.3.3` | Membuka koordinat catatan pada Google Maps. |
| `flutter_local_notifications` | `^19.5.0` | Menampilkan notifikasi lokal pada Android dan iOS setelah catatan disimpan. |
| `sqflite_common_ffi` & `flutter_test` | `^2.3.7+1`, SDK | Pengujian unit database (migrasi v1/v2/v3) dan pengujian widget. |

### Konfigurasi permission perangkat

Permission dideklarasikan pada [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml) (`CAMERA`, izin media, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `POST_NOTIFICATIONS`) dan [Info.plist](ios/Runner/Info.plist) untuk kamera, galeri, dan GPS. Izin notifikasi iOS diminta saat catatan disimpan.

---

<a id="instalasi"></a>

## Langkah menjalankan aplikasi

1. Pastikan Flutter SDK (`>= 3.9.2`), Dart, dan Android toolchain terpasang (`flutter doctor`).
2. Masuk ke direktori proyek dan unduh dependensi:

```sh
flutter pub get
```

3. Pastikan emulator atau perangkat Android terhubung (`flutter devices`), lalu jalankan aplikasi:

```sh
flutter run
```

4. Untuk menjalankan analisis statis, pengujian otomatis, dan build APK debug:

```sh
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
```

APK debug dibuat pada `build/app/outputs/flutter-apk/app-debug.apk`. Pasang ke perangkat Android yang terhubung dengan:

```sh
flutter install
```

Saat pertama memakai kamera, galeri, lokasi, atau notifikasi, izinkan akses yang diminta sistem. Galeri dan foto disimpan lokal; membuka Google Maps memerlukan koneksi internet.

<a id="pengujian"></a>

## Pengujian dan status verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| Tes unit dan widget | 24 tes lulus (`flutter test --no-pub`) |
| Analisis Dart | Bersih (`flutter analyze --no-pub`) |
| Build Android | APK debug berhasil dibuat |
| Peta | URL koordinat Google Maps diuji otomatis |
| Notifikasi | Pemanggilan notifikasi diuji dengan klien tiruan |
| Kamera, galeri, GPS, izin sistem | Kode dan alur UI tersedia; uji perangkat nyata diperlukan untuk memastikan perilaku OS/perangkat |

Tes otomatis untuk peta dan notifikasi tidak menggantikan pengujian izin, sensor GPS, kamera, dan notifikasi sistem pada ponsel fisik.

---

## Struktur proyek

```text
lib/
├── main.dart                               # Entry point & konfigurasi tema aktif
├── db/database_helper.dart                 # SQLite v3, migrasi v1->v2->v3, dan CRUD
├── models/note.dart                        # Model Note + field foto & koordinat GPS
├── services/
│   ├── device_capability_service.dart      # Akses kamera, galeri, file lokal, GPS & permission
│   ├── local_notification_service.dart     # Notifikasi setelah catatan disimpan
│   ├── map_service.dart                    # Membuka koordinat catatan di Google Maps
│   └── settings_service.dart               # SharedPreferences (tema, urutan, auto GPS)
├── screens/
│   ├── home_screen.dart                    # Koleksi, filter lampiran, preferensi, kartu
│   └── note_form_screen.dart               # Editor, kamera/galeri, GPS, peta, validasi
└── theme/app_theme.dart                    # Palet warna Sage & Material 3 (terang/gelap)
```

---

<a id="laporan"></a>

## Laporan UAS

- [Laporan PDF](laporan/240605110082_Muhammad_Alif_Mujaddid_UAS.pdf)
- [Laporan Word](laporan/Laporan_Catatan_Harian_Muhammad_Alif_Mujaddid.docx)
- [Bukti pengujian](laporan/hasil_pengujian.txt) dan [hasil analisis](laporan/hasil_analisis.txt)

## Identitas pengembang

- **Nama**: Muhammad Alif Mujaddid
- **NIM**: 240605110082
- **Kelas**: A
- **Program Studi / Fakultas**: Teknik Informatika — Fakultas Sains dan Teknologi
- **Perguruan Tinggi**: Universitas Islam Negeri Maulana Malik Ibrahim Malang
- **Mata Kuliah**: Pemrograman Multiplatform (UAS)
