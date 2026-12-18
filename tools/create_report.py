from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'build' / 'report_tools'))

from docx import Document
from docx.shared import Cm, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn

OUT = ROOT / 'laporan'
DOCX = OUT / 'Laporan_Catatan_Harian_Muhammad_Alif_Mujaddid.docx'
LOGO = ROOT / 'tools' / 'logo_uin.png'
GREEN = '315E4B'
MUTED = '59665E'

doc = Document()
section = doc.sections[0]
section.page_width = Cm(21)
section.page_height = Cm(29.7)
section.top_margin = Cm(2.1)
section.bottom_margin = Cm(1.9)
section.left_margin = Cm(2.5)
section.right_margin = Cm(2.3)
section.header_distance = Cm(.9)
section.footer_distance = Cm(.9)
section.different_first_page_header_footer = True

normal = doc.styles['Normal']
normal.font.name = 'Calibri'
normal.font.size = Pt(11)
normal.font.color.rgb = RGBColor.from_string('25332B')
normal.paragraph_format.line_spacing = 1.15
normal.paragraph_format.space_after = Pt(7)

for name, size in [('Title', 28), ('Heading 1', 18), ('Heading 2', 13), ('Heading 3', 11)]:
    style = doc.styles[name]
    style.font.name = 'Calibri'
    style.font.size = Pt(size)
    style.font.color.rgb = RGBColor.from_string(GREEN)
    style.font.bold = True
    style.paragraph_format.space_before = Pt(11)
    style.paragraph_format.space_after = Pt(6)

for name in ['Caption', 'Subtitle']:
    doc.styles[name].font.name = 'Calibri'
    doc.styles[name].font.color.rgb = RGBColor.from_string(MUTED)
doc.styles['Caption'].font.size = Pt(9)

header = section.header.paragraphs[0]
header.text = 'LAPORAN UAS PEMROGRAMAN MULTIPLATFORM  |  APLIKASI CATATAN HARIAN'
header.runs[0].font.size = Pt(8)
header.runs[0].font.color.rgb = RGBColor.from_string(MUTED)

footer = section.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.RIGHT
r = footer.add_run('Muhammad Alif Mujaddid  •  240605110082  •  Kelas A     |     ')
r.font.size = Pt(8)
r.font.color.rgb = RGBColor.from_string(MUTED)
fld = OxmlElement('w:fldSimple')
fld.set(qn('w:instr'), 'PAGE')
footer._p.append(fld)

list_counter = 0


def p(text='', style=None, align=None):
    global list_counter
    if style == 'List Number':
        list_counter += 1
        para = doc.add_paragraph(f'{list_counter}. {text}')
        para.paragraph_format.left_indent = Cm(.55)
        para.paragraph_format.first_line_indent = Cm(-.55)
        return para
    para = doc.add_paragraph(text, style)
    if align is not None:
        para.alignment = align
    return para


def h(text, level=1):
    global list_counter
    list_counter = 0
    return doc.add_heading(text, level)


def page(title, level=1):
    doc.add_page_break()
    return h(title, level)


def shade(cell, fill):
    props = cell._tc.get_or_add_tcPr()
    shd = OxmlElement('w:shd')
    shd.set(qn('w:fill'), fill)
    props.append(shd)


def table(headers, rows, widths=None):
    t = doc.add_table(rows=1, cols=len(headers))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    for i, text in enumerate(headers):
        c = t.rows[0].cells[i]
        c.text = text
        shade(c, GREEN)
        for run in c.paragraphs[0].runs:
            run.bold = True
            run.font.color.rgb = RGBColor(255, 255, 255)
    for index, row in enumerate(rows):
        cells = t.add_row().cells
        for i, value in enumerate(row):
            cells[i].text = str(value)
            if index % 2 == 0:
                shade(cells[i], 'F0F4EE')
    for row in t.rows:
        trPr = row._tr.get_or_add_trPr()
        cant = OxmlElement('w:cantSplit')
        trPr.append(cant)
        for i, cell in enumerate(row.cells):
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if widths:
                cell.width = Cm(widths[i])
            for para in cell.paragraphs:
                para.paragraph_format.space_before = Pt(4)
                para.paragraph_format.space_after = Pt(5)
                para.paragraph_format.line_spacing = 1.06
                for run in para.runs:
                    run.font.size = Pt(9)
    p().paragraph_format.space_after = Pt(0)
    return t


def code(text):
    para = p()
    para.paragraph_format.space_before = Pt(3)
    para.paragraph_format.space_after = Pt(8)
    para.paragraph_format.line_spacing = 1.05
    para.paragraph_format.left_indent = Cm(.25)
    para.paragraph_format.right_indent = Cm(.25)
    lines = text.splitlines()
    for idx, line in enumerate(lines):
        suffix = '\n' if idx < len(lines) - 1 else ''
        run = para.add_run(line + suffix)
        run.font.name = 'Consolas'
        run.font.size = Pt(8.5)
    props = para._p.get_or_add_pPr()
    shd = OxmlElement('w:shd')
    shd.set(qn('w:fill'), 'F0F4EE')
    props.append(shd)


def shots(items, width_cm=4.85):
    t = doc.add_table(rows=2, cols=2)
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    for i, (filename, caption) in enumerate(items):
        t.columns[i].width = Cm(8)
        c = t.cell(0, i)
        c.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.TOP
        para = c.paragraphs[0]
        para.alignment = WD_ALIGN_PARAGRAPH.CENTER
        para.paragraph_format.space_after = Pt(2)
        para.add_run().add_picture(str(OUT / 'screenshots' / filename), width=Cm(width_cm))
        cap = t.cell(1, i).paragraphs[0]
        cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
        cap.paragraph_format.space_after = Pt(4)
        run = cap.add_run(caption)
        run.italic = True
        run.font.size = Pt(8.5)
    borders = OxmlElement('w:tblBorders')
    for side in ['top', 'left', 'bottom', 'right', 'insideH', 'insideV']:
        border = OxmlElement('w:' + side)
        border.set(qn('w:val'), 'nil')
        borders.append(border)
    t._tbl.tblPr.append(borders)


# ==============================================================================
# COVER
# ==============================================================================
p1 = p('LAPORAN UJIAN AKHIR SEMESTER (UAS)', align=WD_ALIGN_PARAGRAPH.CENTER)
p1.runs[0].bold = True
p1.runs[0].font.size = Pt(14)
p1.runs[0].font.color.rgb = RGBColor.from_string(GREEN)

p2 = p('MATAKULIAH PEMROGRAMAN MULTIPLATFORM', align=WD_ALIGN_PARAGRAPH.CENTER)
p2.runs[0].bold = True
p2.runs[0].font.size = Pt(12)
p2.runs[0].font.color.rgb = RGBColor.from_string(MUTED)

p()
t_title = p('PENGEMBANGAN APLIKASI\nCATATAN HARIAN', 'Title', align=WD_ALIGN_PARAGRAPH.CENTER)
t_title.paragraph_format.space_before = Pt(4)
t_title.paragraph_format.space_after = Pt(6)
sub = p(
    'Integrasi Kemampuan Perangkat Mobile (Kamera, Galeri, File Lokal, dan GPS),\n'
    'Pemrograman Asinkron, serta Persistensi Data Lokal (SQLite & Shared Preferences)',
    'Subtitle',
    align=WD_ALIGN_PARAGRAPH.CENTER,
)
sub.paragraph_format.space_after = Pt(16)

if LOGO.exists():
    logo_p = p(align=WD_ALIGN_PARAGRAPH.CENTER)
    logo_p.paragraph_format.space_after = Pt(16)
    logo_p.add_run().add_picture(str(LOGO), width=Cm(5.2))

identity = [
    ('Nama Mahasiswa', 'Muhammad Alif Mujaddid'),
    ('Nomor Induk Mahasiswa (NIM)', '240605110082'),
    ('Kelas', 'A'),
    ('Mata Kuliah', 'Pemrograman Multiplatform'),
    ('Jurusan', 'Teknik Informatika'),
    ('Fakultas', 'Fakultas Sains dan Teknologi'),
    ('Perguruan Tinggi', 'Universitas Islam Negeri Maulana Malik Ibrahim Malang'),
    ('Tahun Penyusunan', '2026'),
]
table(['IDENTITAS', 'KETERANGAN'], identity, [5.4, 10.8])

p()
foot_cover = p(
    'JURUSAN TEKNIK INFORMATIKA\nFAKULTAS SAINS DAN TEKNOLOGI\n'
    'UNIVERSITAS ISLAM NEGERI MAULANA MALIK IBRAHIM MALANG\n2026',
    align=WD_ALIGN_PARAGRAPH.CENTER,
)
for r_cov in foot_cover.runs:
    r_cov.bold = True
    r_cov.font.size = Pt(10.5)
    r_cov.font.color.rgb = RGBColor.from_string(GREEN)

# ==============================================================================
# BAB I. PENDAHULUAN
# ==============================================================================
page('BAB I. PENDAHULUAN')

h('1.1. Latar Belakang dan Gambaran Aplikasi', 2)
p(
    'Aktivitas perkuliahan, pekerjaan, maupun kegiatan pribadi sehari-hari sering menghasilkan informasi penting yang perlu dicatat dengan cepat, seperti ringkasan materi, ide proyek, atau hasil observasi lapangan. Pada Tugas Ujian Tengah Semester (UTS) sebelumnya, telah dikembangkan aplikasi mobile berbasis Flutter dan bahasa pemrograman Dart bernama Catatan Harian yang mendukung penyimpanan lokal luring (offline-first) menggunakan dua teknik data persistence, yaitu SQLite (tabel notes pada catatan.db) dan Shared Preferences.'
)
p(
    'Meskipun aplikasi UTS telah mampu mengelola catatan teks beserta kategori, warna kartu, pencarian, dan penyematan, catatan berbasis teks saja sering kali belum cukup untuk mendokumentasikan konteks kejadian nyata—misalnya foto papan tulis di kelas, dokumentasi praktikum, atau titik koordinat lokasi kegiatan. Oleh karena itu, pada pengembangan Ujian Akhir Semester (UAS) ini, aplikasi Catatan Harian dilanjutkan dengan mengintegrasikan fitur yang memanfaatkan kemampuan perangkat mobile (device capabilities), yaitu akses kamera, akses galeri foto, pengelolaan file lokal permanen, dan akses lokasi GPS.'
)
p(
    'Aplikasi ini ditujukan bagi mahasiswa, pekerja, maupun pengguna umum yang membutuhkan buku catatan digital ringan, bebas ketergantungan akun cloud, serta mampu mengikat bukti visual (foto) dan spasial (koordinat GPS) ke dalam setiap catatan secara terstruktur.'
)

h('1.2. Fitur Aplikasi', 2)
p('Aplikasi Catatan Harian versi UAS mempertahankan seluruh fungsionalitas utama dari UTS sekaligus menambahkan kemampuan perangkat baru secara terintegrasi:')
table(
    ['KELOMPOK FITUR', 'RINCIAN FUNGSI'],
    [
        ('Fitur Utama UTS (Dipertahankan)', 'Tambah, baca, edit, dan hapus catatan (SQLite); validasi judul/isi kosong; penghitung kata; kategori (Pribadi, Kuliah, Kerja, Ide); 4 pilihan warna kartu (Sage, Pasir, Langit, Rose); sematkan catatan; pencarian case-insensitive; pengurutan terbaru/terlama; tampilan Grid/Daftar responsif; tema terang/gelap; konfirmasi hapus dan keluar form.'),
        ('Akses Kamera & Galeri (UAS)', 'Mengambil foto langsung dari kamera perangkat atau memilih gambar dari galeri melalui image_picker, dilengkapi pratinjau kartu, dialog pratinjau penuh, serta tombol hapus lampiran.'),
        ('Pengelolaan File Lokal (UAS)', 'Menyalin berkas foto terpilih secara asinkron ke folder permanen note_photos/ di direktori dokumen aplikasi (path_provider) dan membersihkan file yatim saat foto dilepas atau catatan dihapus.'),
        ('Akses Lokasi GPS (UAS)', 'Mengambil koordinat latitude, longitude, dan akurasi meter perangkat secara real-time melalui geolocator serta menampilkannya sebagai label lokasi pada editor dan kartu beranda.'),
        ('Integrasi Peta Digital (UAS)', 'Tombol peta pada editor dan kartu beranda membuka koordinat catatan di Google Maps melalui url_launcher.'),
        ('Notifikasi Lokal (UAS)', 'Setelah catatan berhasil disimpan, aplikasi meminta izin notifikasi pada Android/iOS dan menampilkan notifikasi lokal; penolakan izin tidak membatalkan penyimpanan.'),
        ('Penanganan Izin Perangkat (UAS)', 'Memeriksa dan meminta izin kamera, galeri, dan lokasi; menangani kondisi ditolak sementara, ditolak permanen (navigasi ke Pengaturan Aplikasi), layanan GPS mati (navigasi ke Pengaturan Lokasi), perangkat tanpa kamera, dan batas waktu.'),
        ('Integrasi Filter & Preferensi (UAS)', 'Filter cepat Berfoto dan Berlokasi pada beranda yang dapat digabungkan dengan pencarian/kategori/sematan, serta opsi "Otomatis sematkan lokasi GPS" yang dipersistenkan di Shared Preferences.'),
    ],
    [4.6, 11.6],
)

# ==============================================================================
# BAB II. PEMBAHASAN
# ==============================================================================
page('BAB II. PEMBAHASAN')

h('2.1. Desain Antarmuka Pengguna (User Interface)', 2)
p(
    'Antarmuka Catatan Harian dirancang menggunakan Material 3 dengan warna identitas hijau sage (#315E4B) dan latar krem lembut (#F7F8F2) pada mode terang serta permukaan gelap bernuansa hijau hutan pada mode gelap. Komponen utama aplikasi terdiri atas dua layar utama (HomeScreen dan NoteFormScreen) beserta panel bottom sheet dan dialog umpan balik.'
)
table(
    ['HALAMAN / KOMPONEN', 'FUNGSI UTAMA'],
    [
        ('HomeScreen (Beranda)', 'Menampilkan ringkasan jumlah catatan, kolom pencarian, chip filter (Disematkan, Berfoto, Berlokasi, serta kategori), pengurutan waktu, pengalih Grid/Daftar, kartu catatan dengan pratinjau foto, badge koordinat GPS, dan tombol buka peta.'),
        ('Panel Preferensi Aplikasi', 'Bottom sheet pada beranda untuk mengatur tema gelap, urutan catatan terbaru/terlama, dan preferensi otomatis sematkan lokasi GPS saat membuat catatan baru.'),
        ('NoteFormScreen (Editor)', 'Menyediakan kolom judul, isi catatan, penghitung kata, panel pengaturan kategori/warna/sematan, bilah aksi perangkat (Kamera, Galeri, Lokasi GPS), kartu pratinjau foto, kartu koordinat GPS dengan tombol buka peta, serta indikator proses asinkron.'),
        ('Dialog Izin & Konfirmasi', 'Menampilkan penjelasan informatif beserta tombol pintasan Buka Pengaturan / Aktifkan GPS saat izin ditolak atau layanan lokasi nonaktif, serta konfirmasi sebelum menghapus catatan atau membuang perubahan.'),
    ],
    [4.8, 11.4],
)

page('TAMPILAN ANTARMUKA PENGGUNA (SCREENSHOT)', 2)
shots([
    ('01_beranda_terang.png', 'Gambar 1. Beranda tema terang dengan ringkasan, filter Berfoto/Berlokasi, dan kartu berlampiran.'),
    ('02_beranda_gelap.png', 'Gambar 2. Beranda dalam tema gelap dengan penyesuaian warna permukaan dan kartu.'),
])
p().paragraph_format.space_after = Pt(2)
shots([
    ('03_editor_catatan.png', 'Gambar 3. Editor catatan dilengkapi tombol Kamera, Galeri, Lokasi GPS, serta pratinjau lampiran.'),
    ('04_pengaturan_catatan.png', 'Gambar 4. Panel Atur catatan untuk memilih kategori, warna kartu, dan status sematan.'),
])

page('LANJUTAN — TAMPILAN ANTARMUKA PENGGUNA', 2)
shots([
    ('05_pencarian.png', 'Gambar 5. Pencarian kata kunci "UAS" pada judul, isi, dan label lokasi catatan.'),
    ('06_filter_kategori_sematan.png', 'Gambar 6. Filter gabungan Berfoto dan Berlokasi pada koleksi beranda.'),
])
p().paragraph_format.space_after = Pt(2)
shots([
    ('07_validasi_form.png', 'Gambar 7. Validasi form menolak judul dan isi kosong sebelum penyimpanan.'),
    ('08_konfirmasi_hapus.png', 'Gambar 8. Dialog konfirmasi sebelum penghapusan catatan dan berkas foto lokal.'),
])

page('LANJUTAN — PENANGANAN IZIN DAN PREFERENSI', 2)
shots([
    ('09_izin_ditolak_dialog.png', 'Gambar 9. Dialog penanganan izin kamera ditolak permanen dengan tombol Buka Pengaturan.'),
    ('10_preferensi_aplikasi.png', 'Gambar 10. Panel Preferensi Aplikasi untuk tema, urutan, dan otomatis GPS via Shared Preferences.'),
], width_cm=5.8)
p().paragraph_format.space_after = Pt(4)
p(
    'Catatan metode pengambilan gambar: seluruh gambar di atas dirender langsung dari widget Flutter aplikasi menggunakan harness pengujian (tools/report_capture_test.dart) pada viewport 420 x 860 piksel logis (PNG 840 x 1720 piksel) dengan data demonstrasi.',
).runs[0].italic = True

# 2.2 Persiapan Project dan Package
page('2.2. Persiapan Project dan Package', 2)
p('Proyek dibangun dengan Flutter 3.47.7 dan Dart 3.13.5 dengan struktur direktori yang terorganisasi berdasarkan tanggung jawab masing-masing lapisan:')
code(
    'lib/\n'
    '├── main.dart                           # Entry point CatatanApp & manajemen tema\n'
    '├── models/note.dart                    # Entitas Note + atribut foto & koordinat GPS\n'
    '├── db/database_helper.dart             # SQLite catatan.db (skema v3 & migrasi v1/v2->v3)\n'
    '├── services/\n'
    '│   ├── device_capability_service.dart  # Layanan kamera, galeri, file lokal, GPS & izin\n'
    '│   └── settings_service.dart           # Preferensi Shared Preferences\n'
    '├── screens/\n'
    '│   ├── home_screen.dart                # Beranda, filter lampiran, preferensi, daftar/grid\n'
    '│   └── note_form_screen.dart           # Editor catatan & integrasi device capabilities\n'
    '└── theme/app_theme.dart                # Tema Material 3 & palet warna'
)

p('Package tambahan yang ditambahkan pada tahap UAS beserta fungsi dan alasannya tercantum pada tabel berikut:')
table(
    ['PACKAGE', 'VERSI', 'FUNGSI DAN ALASAN PENGGUNAAN'],
    [
        ('image_picker', '^1.2.4', 'Menyediakan antarmuka multiplatform untuk mengambil foto melalui kamera perangkat maupun memilih gambar dari galeri.'),
        ('geolocator', '^14.2.0', 'Mengakses layanan lokasi GPS perangkat (pemeriksaan GPS aktif, izin lokasi, dan pembacaan posisi akurat).'),
        ('permission_handler', '^12.0.1', 'Memeriksa dan meminta izin runtime (kamera & galeri) secara eksplisit serta membuka halaman Pengaturan Aplikasi saat izin diblokir.'),
        ('path_provider', '^2.1.7', 'Memperoleh direktori dokumen aplikasi yang persisten agar salinan foto tidak terhapus otomatis oleh sistem operasi seperti folder cache sementara.'),
        ('url_launcher', '^6.3.3', 'Membuka koordinat lokasi catatan pada Google Maps atau browser.'),
        ('flutter_local_notifications', '^19.5.0', 'Menampilkan notifikasi lokal setelah catatan berhasil disimpan.'),
    ],
    [3.4, 1.8, 11.0],
)

p('Agar kemampuan perangkat dapat berjalan pada sistem operasi target, izin dan deskripsi penggunaan dikonfigurasi pada android/app/src/main/AndroidManifest.xml (serta ios/Runner/Info.plist untuk iOS):')
code(
    '<uses-feature android:name="android.hardware.camera" android:required="false" />\n'
    '<uses-permission android:name="android.permission.CAMERA" />\n'
    '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />\n'
    '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />\n'
    '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />\n'
    '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />\n'
    '<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />'
)

# 2.3 Implementasi Device Capabilities
h('2.3. Implementasi Device Capabilities', 2)
p(
    'Seluruh akses ke perangkat keras dan sensor dipusatkan pada lib/services/device_capability_service.dart melalui kelas DeviceCapabilityService yang mengimplementasikan antarmuka abstrak DeviceCapabilityClient. Pendekatan ini memisahkan logika platform dari UI sekaligus memudahkan pengujian otomatis.'
)
p('1) Akses Kamera, Galeri, Permission, dan Pengelolaan File Lokal:', 'List Bullet') if False else p('A. Akses Kamera, Galeri, Izin Media, dan Penyimpanan File Permanen')
p(
    'Sebelum membuka kamera atau galeri, _ensureMediaPermission memeriksa status izin menggunakan Permission.camera atau Permission.photos. Jika izin ditolak sementara, sistem memanggil .request(). Jika izin berstatus permanentlyDenied, aplikasi melempar DeviceCapabilityException dengan flag canOpenAppSettings = true agar UI menampilkan dialog menuju Pengaturan Aplikasi. Setelah gambar dipilih melalui ImagePicker.pickImage (dengan batas kualitas 85% dan lebar maks 1600 px), berkas disalin secara asinkron ke subdirektori note_photos/ pada getApplicationDocumentsDirectory().'
)
code(
    'Future<String?> pickAndSaveImage(ImageSource source) async {\n'
    '  await _ensureMediaPermission(source);\n'
    '  final picked = await _imagePicker\n'
    '      .pickImage(source: source, imageQuality: 85, maxWidth: 1600)\n'
    '      .timeout(const Duration(seconds: 60));\n'
    '  if (picked == null) return null;\n'
    '  final docsDir = await getApplicationDocumentsDirectory();\n'
    '  final photosDir = Directory(p.join(docsDir.path, \'note_photos\'));\n'
    '  if (!await photosDir.exists()) await photosDir.create(recursive: true);\n'
    '  final targetPath = p.join(photosDir.path, \'note_${DateTime.now().millisecondsSinceEpoch}.jpg\');\n'
    '  final savedFile = await File(picked.path).copy(targetPath);\n'
    '  return savedFile.path;\n'
    '}'
)

p('B. Akses Lokasi GPS dan Penanganan Kondisi Layanan/Izin')
p(
    'Pada metode captureCurrentLocation(), aplikasi memverifikasi apakah layanan lokasi (GPS) aktif melalui Geolocator.isLocationServiceEnabled(). Jika GPS mati, dilempar DeviceCapabilityException bertipe serviceDisabled dengan canOpenLocationSettings = true. Selanjutnya izin diperiksa (denied / deniedForever) sebelum memanggil Geolocator.getCurrentPosition dengan akurasi tinggi dan batas waktu 18 detik.'
)
code(
    'Future<DeviceLocationResult> captureCurrentLocation() async {\n'
    '  if (!await Geolocator.isLocationServiceEnabled()) {\n'
    '    throw const DeviceCapabilityException(\n'
    '      type: DeviceIssueType.serviceDisabled,\n'
    '      title: \'Layanan GPS nonaktif\',\n'
    '      message: \'Aktifkan layanan lokasi (GPS) pada perangkat...\',\n'
    '      canOpenLocationSettings: true,\n'
    '    );\n'
    '  }\n'
    '  var permission = await Geolocator.checkPermission();\n'
    '  if (permission == LocationPermission.denied) {\n'
    '    permission = await Geolocator.requestPermission();\n'
    '  }\n'
    '  if (permission == LocationPermission.deniedForever) {\n'
    '    throw const DeviceCapabilityException(..., canOpenAppSettings: true);\n'
    '  }\n'
    '  final pos = await Geolocator.getCurrentPosition(\n'
    '    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),\n'
    '  ).timeout(const Duration(seconds: 18));\n'
    '  return DeviceLocationResult(latitude: pos.latitude, longitude: pos.longitude,\n'
    '      accuracyMeters: pos.accuracy, capturedAt: pos.timestamp);\n'
    '}'
)

p(
    'Ketika terjadi penolakan izin, GPS nonaktif, perangkat tanpa kamera (no_available_camera), atau timeout, NoteFormScreen menangkap DeviceCapabilityException dan menampilkan dialog _showDeviceErrorDialog dengan tombol kontekstual: Buka Pengaturan, Aktifkan GPS, atau Coba lagi.'
)

p('C. Menampilkan Koordinat pada Peta Digital')
p(
    'Koordinat GPS yang tersimpan dapat dibuka melalui tombol Lihat lokasi di peta pada kartu lokasi editor dan kartu catatan di beranda. MapService membentuk URL Google Maps berisi latitude dan longitude, lalu url_launcher membuka aplikasi peta yang tersedia atau browser. Jika tautan gagal dibuka, aplikasi menampilkan pesan dan tetap mempertahankan koordinat pada catatan.'
)
code(
    'Uri locationUri(double latitude, double longitude) => Uri.https(\n'
    '  \'www.google.com\', \'/maps/search/\',\n'
    '  {\'api\': \'1\', \'query\': \'$latitude,$longitude\'},\n'
    ');\n'
    'await launchUrl(locationUri(latitude, longitude),\n'
    '    mode: LaunchMode.externalApplication);'
)

p('D. Notifikasi Lokal setelah Catatan Disimpan')
p(
    'Setelah operasi SQLite berhasil, aplikasi meminta izin notifikasi saat fitur pertama kali digunakan, kemudian menampilkan notifikasi lokal dengan judul catatan. Android memakai izin POST_NOTIFICATIONS pada Android 13 ke atas; iOS memakai permintaan izin notifikasi sistem. Jika pengguna menolak izin atau plugin mengalami gangguan, catatan tetap tersimpan dan alur editor tetap berjalan.'
)
code(
    'final granted = await androidPlugin.requestNotificationsPermission();\n'
    'if (granted != false) {\n'
    '  await plugin.show(1001, \'Catatan berhasil disimpan\', title, details);\n'
    '}'
)

# 2.4 Implementasi Asynchronous Programming
page('2.4. Implementasi Asynchronous Programming', 2)
p(
    'Operasi baca/tulis database SQLite, pembacaan preferensi, penyalinan file foto, pembukaan kamera/galeri/peta, akuisisi sinyal GPS, serta permintaan dan pengiriman notifikasi merupakan proses I/O yang membutuhkan waktu dan berpotensi gagal atau lambat. Seluruh operasi tersebut dijalankan secara asinkron menggunakan Future, async, await, dan .timeout(...) agar thread antarmuka (UI thread) tidak membeku.'
)
table(
    ['KONDISI PROSES ASINKRON', 'MEKANISME PENANGANAN PADA APLIKASI'],
    [
        ('Sedang Berlangsung (Loading)', 'HomeScreen mengaktifkan _loading (CircularProgressIndicator); NoteFormScreen menonaktifkan tombol saat _saving, _pickingMedia, atau _fetchingLocation serta menampilkan indikator progres beserta pesan status ("Memproses foto dari perangkat..." / "Mengambil koordinat GPS...").'),
        ('Berhasil (Success)', 'Memeriksa if (!mounted) return; sebelum memanggil setState, memperbarui state koleksi/pratinjau foto/label GPS, dan menampilkan SnackBar konfirmasi.'),
        ('Kesalahan / Timeout (Error)', 'Menggunakan blok try-on-catch dan TimeoutException (15 detik untuk database, 18 detik untuk GPS, 60 detik untuk media), menonaktifkan indikator loading, serta menampilkan tombol Coba lagi atau dialog bantuan izin.'),
    ],
    [4.6, 11.6],
)

code(
    'Future<void> _captureLocation({bool silentOnError = false}) async {\n'
    '  if (_busy) return;\n'
    '  setState(() => _fetchingLocation = true);\n'
    '  try {\n'
    '    final result = await _device.captureCurrentLocation();\n'
    '    if (!mounted) return;\n'
    '    setState(() {\n'
    '      _fetchingLocation = false;\n'
    '      _latitude = result.latitude;\n'
    '      _longitude = result.longitude;\n'
    '      _locationLabel = result.label;\n'
    '    });\n'
    '  } on DeviceCapabilityException catch (error) {\n'
    '    if (!mounted) return;\n'
    '    setState(() => _fetchingLocation = false);\n'
    '    if (!silentOnError) await _showDeviceErrorDialog(error, onRetry: _captureLocation);\n'
    '  } finally {\n'
    '    if (mounted && _fetchingLocation) setState(() => _fetchingLocation = false);\n'
    '  }\n'
    '}'
)

# 2.5 Implementasi Data Persistence
page('2.5. Implementasi Data Persistence', 2)
p(
    'Aplikasi tetap mempertahankan dan mengembangkan dua teknik penyimpanan data lokal yang sesuai dengan karakteristik data:'
)
p('1) SQLite (catatan.db, versi skema 3) untuk data catatan terstruktur dan metadata lampiran:')
p(
    'Model Note dan DatabaseHelper diperbarui dari skema versi 2 ke versi 3 dengan menambahkan empat kolom baru: image_path (TEXT) untuk menyimpan lokasi file foto lokal permanen, latitude (REAL), longitude (REAL), dan location_label (TEXT) untuk menyimpan koordinat GPS. Metode onUpgrade menjalankan ALTER TABLE secara bertahap untuk oldVersion < 2 dan oldVersion < 3 sehingga catatan lama dari versi UTS tetap utuh.'
)
code(
    'onUpgrade: (db, oldVersion, newVersion) async {\n'
    '  if (oldVersion < 2) { /* tambah category, color_index, is_pinned */ }\n'
    '  if (oldVersion < 3) {\n'
    '    await db.execute(\'ALTER TABLE notes ADD COLUMN image_path TEXT\');\n'
    '    await db.execute(\'ALTER TABLE notes ADD COLUMN latitude REAL\');\n'
    '    await db.execute(\'ALTER TABLE notes ADD COLUMN longitude REAL\');\n'
    '    await db.execute(\'ALTER TABLE notes ADD COLUMN location_label TEXT\');\n'
    '  }\n'
    '}'
)

p('2) Shared Preferences (SettingsService) untuk preferensi ringan bertipe key-value:')
p(
    'Selain mempertahankan kunci dark_mode (tema gelap) dan sort_newest (urutan catatan), SettingsService kini menyimpan kunci auto_attach_location (bool) yang terhubung dengan fitur baru UAS. Ketika diaktifkan melalui Preferensi Aplikasi, editor catatan baru otomatis memanggil _captureLocation() saat dibuka.'
)
code(
    'static const _kDark = \'dark_mode\';\n'
    'static const _kNewest = \'sort_newest\';\n'
    'static const _kAutoLocation = \'auto_attach_location\';\n'
    'static Future<bool> isAutoAttachLocation() async =>\n'
    '    (await SharedPreferences.getInstance()).getBool(_kAutoLocation) ?? false;\n'
    'static Future<void> setAutoAttachLocation(bool v) async =>\n'
    '    (await SharedPreferences.getInstance()).setBool(_kAutoLocation, v);'
)

# 2.6 Pengujian dan Hasil Implementasi
page('2.6. Pengujian dan Hasil Implementasi', 2)
p(
    'Pengujian otomatis dijalankan menggunakan flutter test dengan flutter_test serta sqflite_common_ffi; sebanyak 24 tes lulus, termasuk tes URL koordinat Google Maps dan pemanggilan notifikasi setelah penyimpanan catatan. flutter analyze tidak menemukan issue dan APK debug Android berhasil dibangun. Tes widget menggunakan klien tiruan untuk fungsi perangkat; kamera, izin sistem, GPS, notifikasi sistem, serta pembukaan Google Maps tetap perlu diverifikasi langsung pada perangkat Android/iOS. Rincian hasil tercantum pada tabel berikut dan log laporan/hasil_pengujian.txt.'
)

table(
    ['ASPEK / FITUR YANG DIUJI', 'LANGKAH PENGUJIAN', 'HASIL YANG DIHARAPKAN', 'HASIL AKTUAL'],
    [
        ('Fungsi utama UTS (CRUD, kategori, warna, sematan, pencarian, validasi)', 'Jalankan skenario CRUD SQLite, pencarian case-insensitive, filter kategori+sematan, validasi form kosong, dan konfirmasi hapus/keluar.', 'Seluruh operasi CRUD, filter, validasi, dan konfirmasi bekerja tanpa error.', 'Lulus (14 skenario UTS lulus 100%).'),
        ('Akses Kamera & Galeri + File Lokal (UAS)', 'Tekan Kamera/Galeri di editor (simulasi DeviceCapabilityClient), lampirkan gambar, simpan catatan, lalu hapus lampiran.', 'Path foto tersimpan dan tampil pada kartu; foto terhapus bersih saat dilepas.', 'Lulus (teruji di widget test & harness render).'),
        ('Akses Lokasi GPS (UAS)', 'Tekan Lokasi GPS di editor, tunggu proses asinkron selesai, simpan catatan ke SQLite.', 'Koordinat latitude, longitude, dan akurasi tampil dan tersimpan dengan catatan.', 'Lulus (koordinat -7.95170, 112.60790 tersimpan).'),
        ('Integrasi Peta Digital (UAS)', 'Tekan tombol peta pada catatan berkoordinat dan periksa URL yang dibentuk.', 'Google Maps terbuka pada koordinat catatan yang dipilih.', 'URL host, path, dan parameter koordinat diuji otomatis; pembukaan aplikasi peta perlu verifikasi perangkat.'),
        ('Notifikasi Lokal (UAS)', 'Simpan catatan dan pastikan klien notifikasi menerima judul catatan.', 'Notifikasi lokal tampil jika izin diberikan; penolakan izin tidak menghambat penyimpanan.', 'Pemanggilan layanan diuji otomatis; izin dan tampilan notifikasi sistem perlu verifikasi perangkat.'),
        ('Penanganan Permission & Layanan GPS', 'Simulasikan izin kamera ditolak permanen dan layanan GPS nonaktif saat tombol ditekan.', 'Dialog informatif muncul beserta tombol Buka Pengaturan atau Aktifkan GPS.', 'Lulus (dialog & callback pengaturan terpanggil).'),
        ('Proses Asynchronous & Timeout', 'Simulasikan database tidak merespons (15 detik) dan error pemuatan/penyimpanan.', 'Loading berhenti saat timeout, pesan error muncul, tombol kembali aktif untuk coba lagi.', 'Lulus (timeout & retry lulus tanpa crash).'),
        ('Persistensi SQLite v3 & Migrasi v1/v2->v3', 'Buka DB legacy v1 dan v2 dengan DatabaseHelper v3, baca data lama, lalu update foto & GPS.', 'Catatan lama utuh dan kolom baru (image_path, latitude, longitude, location_label) tersimpan.', 'Lulus (4/4 tes database_helper_test lulus).'),
        ('Shared Preferences & Ketersediaan Offline', 'Ubah preferensi tema, urutan, dan auto_attach_location; verifikasi operasi luring tanpa internet.', 'Nilai preferensi bertahan dan aplikasi berjalan penuh secara luring di SQLite lokal.', 'Lulus (tes settings & editor auto-GPS lulus).'),
        ('Analisis Statis & Build APK Android', 'Jalankan flutter analyze --no-pub dan flutter build apk --debug --no-pub.', 'Tidak ada issue analisis statis dan berkas app-debug.apk berhasil terbentuk.', 'Lulus (No issues found! & APK debug berhasil).'),
    ],
    [3.3, 4.5, 4.4, 4.0],
)

p('Ringkasan perintah verifikasi dan bukti log:')
code(
    'flutter analyze --no-pub   # Hasil: No issues found! (tersimpan di laporan/hasil_analisis.txt)\n'
    'flutter test --no-pub      # Hasil: 24/24 tes lulus (laporan/hasil_pengujian.txt)\n'
    'flutter build apk --debug  # Hasil: build/app/outputs/flutter-apk/app-debug.apk'
)

# ==============================================================================
# BAB III. PENUTUP
# ==============================================================================
page('BAB III. PENUTUP')

h('3.1. Kesimpulan', 2)
p(
    'Pengembangan aplikasi Catatan Harian untuk Ujian Akhir Semester (UAS) mempertahankan fungsi utama UTS serta mengintegrasikan kamera, galeri foto, penyimpanan file lokal permanen, GPS, pembukaan koordinat pada Google Maps, dan notifikasi lokal setelah catatan disimpan.'
)
p(
    'Penerapan asynchronous programming melalui Future, async/await, timeout, pemeriksaan mounted, serta manajemen state loading menjaga responsivitas antarmuka dan menangani kondisi gagal maupun penolakan izin. SQLite (catatan.db skema versi 3 dengan migrasi aman dari v1 dan v2) menyimpan catatan dan metadata lampiran, sedangkan Shared Preferences menyimpan tema, urutan, dan preferensi otomatis GPS.'
)

h('3.2. Saran', 2)
for text in [
    'Mengembangkan pengingat terjadwal berbasis tanggal dan waktu untuk catatan yang memiliki tenggat.',
    'Menyediakan fitur ekspor/impor cadangan database dan berkas foto dalam format arsip ZIP agar data mudah dipindahkan antarperangkat.',
    'Melakukan pengujian langsung pada berbagai perangkat fisik Android dengan versi OS yang beragam (Android 10 hingga Android 15) untuk memvalidasi perilaku runtime permission dan kamera secara menyeluruh.',
]:
    p(text, 'List Bullet')

# ==============================================================================
# DAFTAR PUSTAKA
# ==============================================================================
h('DAFTAR PUSTAKA', 1)
for ref in [
    'Google LLC. (2026). Flutter Documentation: Building user interfaces, Asynchronous programming, and Persistence. https://docs.flutter.dev/',
    'Dart Team. (2026). Dart Asynchronous Programming: Futures, async, await. https://dart.dev/libraries/async/async-await',
    'Tekartik. (2026). sqflite — SQLite plugin for Flutter. https://pub.dev/packages/sqflite',
    'Flutter Community & Google. (2026). shared_preferences — Flutter plugin for reading and writing simple key-value pairs. https://pub.dev/packages/shared_preferences',
    'Flutter Team. (2026). image_picker — Flutter plugin for selecting images from the Android and iOS image library and taking new pictures with the camera. https://pub.dev/packages/image_picker',
    'Baseflow. (2026). geolocator — Geolocation plugin for Flutter. https://pub.dev/packages/geolocator',
    'Baseflow. (2026). permission_handler — Permission plugin for Flutter. https://pub.dev/packages/permission_handler',
    'Flutter Team. (2026). path_provider — Flutter plugin for finding commonly used locations on the filesystem. https://pub.dev/packages/path_provider',
    'Flutter Team. (2026). url_launcher — Flutter plugin for launching URLs. https://pub.dev/packages/url_launcher',
    'Dexterous. (2026). flutter_local_notifications — Flutter plugin for displaying local notifications. https://pub.dev/packages/flutter_local_notifications',
]:
    p(ref, 'List Bullet')

props = doc.core_properties
props.title = 'Laporan UAS Pemrograman Multiplatform — Aplikasi Catatan Harian'
props.subject = 'UAS Pemrograman Multiplatform — Device Capabilities, Async, SQLite, Shared Preferences'
props.author = 'Muhammad Alif Mujaddid'
props.keywords = '240605110082, Kelas A, Catatan Harian, Flutter, UAS, Multiplatform'
doc.save(DOCX)
print('DOCX saved:', DOCX)
print('embedded_images:', len(doc.inline_shapes))
