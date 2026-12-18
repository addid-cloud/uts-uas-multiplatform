import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts/models/note.dart';
import 'package:uts/screens/home_screen.dart';
import 'package:uts/screens/note_form_screen.dart';
import 'package:uts/services/device_capability_service.dart';
import 'package:uts/theme/app_theme.dart';

class _ReportFakeDeviceClient implements DeviceCapabilityClient {
  final String samplePhotoPath;
  final DeviceCapabilityException? errorToThrow;

  _ReportFakeDeviceClient({required this.samplePhotoPath, this.errorToThrow});

  @override
  Future<DeviceLocationResult> captureCurrentLocation() async {
    if (errorToThrow != null) throw errorToThrow!;
    return DeviceLocationResult(
      latitude: -7.9517,
      longitude: 112.6079,
      accuracyMeters: 10,
      capturedAt: DateTime(2026, 12, 18, 9, 30),
    );
  }

  @override
  Future<void> deleteLocalImage(String? path) async {}

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<String?> pickAndSaveImage(ImageSource source) async {
    if (errorToThrow != null) throw errorToThrow!;
    return samplePhotoPath;
  }
}

Future<String> createDemoPhotoFile() async {
  final file = File('build/demo_note_photo.png');
  await file.parent.create(recursive: true);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 640, 360));

  // Background gradient-like sage & warm cream landscape illustration
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 640, 360),
    Paint()..color = const Color(0xFFDCE8D6),
  );
  canvas.drawCircle(
    const Offset(520, 86),
    46,
    Paint()..color = const Color(0xFFF6D992),
  );
  final hill1 = Path()
    ..moveTo(0, 260)
    ..quadraticBezierTo(160, 150, 350, 230)
    ..quadraticBezierTo(500, 175, 640, 235)
    ..lineTo(640, 360)
    ..lineTo(0, 360)
    ..close();
  canvas.drawPath(hill1, Paint()..color = const Color(0xFF5A8A6F));

  final hill2 = Path()
    ..moveTo(0, 290)
    ..quadraticBezierTo(210, 225, 420, 290)
    ..quadraticBezierTo(540, 255, 640, 285)
    ..lineTo(640, 360)
    ..lineTo(0, 360)
    ..close();
  canvas.drawPath(hill2, Paint()..color = const Color(0xFF315E4B));

  final picture = recorder.endRecording();
  final image = await picture.toImage(640, 360);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
  return file.path;
}

List<Note> buildDemoNotes(String samplePhotoPath) => [
  Note(
    id: 1,
    title: 'Observasi Lapangan UAS',
    content:
        'Dokumentasi foto kampus dan koordinat GPS berhasil direkam lalu disimpan ke SQLite secara lokal.',
    category: 'Kuliah',
    isPinned: true,
    colorIndex: 0,
    createdAt: DateTime(2026, 12, 18, 9, 15),
    imagePath: samplePhotoPath,
    latitude: -7.9517,
    longitude: 112.6079,
    locationLabel: 'GPS (-7.95170, 112.60790 · ±10 m)',
  ),
  Note(
    id: 2,
    title: 'Ide fitur pengingat',
    content:
        'Menambahkan lampiran foto dan penanda lokasi agar setiap catatan kegiatan lebih kontekstual.',
    category: 'Ide',
    colorIndex: 1,
    createdAt: DateTime(2026, 12, 18, 8, 30),
    latitude: -7.9524,
    longitude: 112.6085,
    locationLabel: 'GPS (-7.95240, 112.60850 · ±14 m)',
  ),
  Note(
    id: 3,
    title: 'Rencana akhir pekan',
    content:
        'Merapikan meja belajar, membaca buku, dan menyiapkan agenda minggu depan.',
    category: 'Pribadi',
    colorIndex: 2,
    createdAt: DateTime(2026, 12, 17, 16),
  ),
];

Future<void> fonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    const base = 'A:/Code/flutter/flutter/bin/cache/artifacts/material_fonts';
    for (final entry in {
      'MaterialIcons': ['materialicons-regular.otf'],
      'Roboto': [
        'roboto-regular.ttf',
        'roboto-medium.ttf',
        'roboto-bold.ttf',
        'roboto-black.ttf',
      ],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final name in entry.value) {
        loader.addFont(
          File(
            '$base/$name',
          ).readAsBytes().then((bytes) => bytes.buffer.asByteData()),
        );
      }
      await loader.load();
    }
  });
}

Future<GlobalKey> mount(
  WidgetTester tester,
  Widget screen, {
  bool dark = false,
  String? preloadImagePath,
}) async {
  tester.view.physicalSize = const Size(420, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // Harness dokumentasi ini dijalankan melalui flutter test.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  await fonts(tester);
  if (preloadImagePath != null) {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await precacheImage(
        FileImage(File(preloadImagePath)),
        tester.element(find.byType(SizedBox)),
      );
    });
  }
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(dark ? Brightness.dark : Brightness.light),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return key;
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
  });
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    await File(
      'laporan/screenshots/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    img.dispose();
  });
  expect(tester.takeException(), isNull);
}

void main() {
  late String samplePhotoPath;
  late List<Note> demoNotes;

  setUpAll(() async {
    samplePhotoPath = await createDemoPhotoFile();
    demoNotes = buildDemoNotes(samplePhotoPath);
  });

  HomeScreen home({bool dark = false}) => HomeScreen(
    isDark: dark,
    onToggleTheme: () async {},
    loadNotes: ({bool newestFirst = true}) async => demoNotes,
    deviceService: _ReportFakeDeviceClient(samplePhotoPath: samplePhotoPath),
  );

  testWidgets('report home light', (tester) async {
    final key = await mount(tester, home(), preloadImagePath: samplePhotoPath);
    await capture(tester, key, '01_beranda_terang');
  });

  testWidgets('report home dark', (tester) async {
    final key = await mount(
      tester,
      home(dark: true),
      dark: true,
      preloadImagePath: samplePhotoPath,
    );
    await capture(tester, key, '02_beranda_gelap');
  });

  testWidgets('report editor with photo and GPS', (tester) async {
    final key = await mount(
      tester,
      NoteFormScreen(
        note: demoNotes.first,
        deviceService: _ReportFakeDeviceClient(samplePhotoPath: samplePhotoPath),
        autoAttachLocation: false,
      ),
      preloadImagePath: samplePhotoPath,
    );
    await capture(tester, key, '03_editor_catatan');
  });

  testWidgets('report options', (tester) async {
    final key = await mount(
      tester,
      NoteFormScreen(
        note: demoNotes.first,
        deviceService: _ReportFakeDeviceClient(samplePhotoPath: samplePhotoPath),
        autoAttachLocation: false,
      ),
      preloadImagePath: samplePhotoPath,
    );
    await tester.tap(find.byTooltip('Atur catatan'));
    await tester.pumpAndSettle();
    await capture(tester, key, '04_pengaturan_catatan');
  });

  testWidgets('report search', (tester) async {
    final key = await mount(tester, home(), preloadImagePath: samplePhotoPath);
    await tester.enterText(find.byType(TextField), 'UAS');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await capture(tester, key, '05_pencarian');
  });

  testWidgets('report category and attachment filter', (tester) async {
    final key = await mount(tester, home(), preloadImagePath: samplePhotoPath);
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Berfoto'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Berfoto'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Berlokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Berlokasi'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await tester.pumpAndSettle();
    await capture(tester, key, '06_filter_kategori_sematan');
  });

  testWidgets('report validation', (tester) async {
    final key = await mount(
      tester,
      NoteFormScreen(
        deviceService: _ReportFakeDeviceClient(samplePhotoPath: samplePhotoPath),
        autoAttachLocation: false,
      ),
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    await capture(tester, key, '07_validasi_form');
  });

  testWidgets('report delete confirmation', (tester) async {
    final key = await mount(tester, home());
    final menu = find.byTooltip('Opsi catatan').first;
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus catatan'));
    await tester.pumpAndSettle();
    await capture(tester, key, '08_konfirmasi_hapus');
  });

  testWidgets('report permission denied dialog', (tester) async {
    final key = await mount(
      tester,
      NoteFormScreen(
        autoAttachLocation: false,
        deviceService: _ReportFakeDeviceClient(
          samplePhotoPath: samplePhotoPath,
          errorToThrow: const DeviceCapabilityException(
            type: DeviceIssueType.permissionPermanentlyDenied,
            title: 'Izin kamera diblokir',
            message:
                'Izin kamera ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan akses kamera.',
            canOpenAppSettings: true,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Kamera'));
    await tester.pumpAndSettle();
    await capture(tester, key, '09_izin_ditolak_dialog');
  });

  testWidgets('report app preferences sheet', (tester) async {
    final key = await mount(tester, home());
    await tester.tap(find.byTooltip('Preferensi aplikasi'));
    await tester.pumpAndSettle();
    await capture(tester, key, '10_preferensi_aplikasi');
  });
}
