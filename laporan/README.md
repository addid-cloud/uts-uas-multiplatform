# Berkas Laporan Catatan Harian (UAS Pemrograman Multiplatform)

- `Laporan_Catatan_Harian_Muhammad_Alif_Mujaddid.docx`: Laporan Word sesuai struktur UAS dengan 10 screenshot aplikasi dan logo resmi UIN Maulana Malik Ibrahim Malang.
- `Laporan_Catatan_Harian_Muhammad_Alif_Mujaddid.pdf`: Salinan PDF hasil ekspor Microsoft Word.
- `240605110082_Muhammad_Alif_Mujaddid_UAS.pdf`: Salinan PDF siap unggah ke Google Drive.
- `screenshots/`: Sepuluh screenshot PNG resolusi 840 x 1720 piksel (viewport 420 x 860 piksel logis).
- `Screenshots_Catatan_Harian.zip`: Arsip seluruh screenshot.
- `hasil_analisis.txt`: Bukti analisis statis (`flutter analyze --no-pub`).
- `hasil_pengujian.txt`: Bukti 24 tes fungsional (`flutter test --no-pub`).

## Reproduksi Screenshot & Laporan

```sh
flutter test --no-pub tools/report_capture_test.dart
python tools/create_report.py
python tools/render_report.py
python tools/check_report.py
```
