import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts/models/note.dart';
import 'package:uts/screens/note_form_screen.dart';
import 'package:uts/services/device_capability_service.dart';
import 'package:uts/services/local_notification_service.dart';
import 'package:uts/theme/app_theme.dart';

class FakeDeviceCapabilityClient implements DeviceCapabilityClient {
  Future<String?> Function(ImageSource source)? onPickImage;
  Future<DeviceLocationResult> Function()? onCaptureLocation;
  final List<String> deletedImages = [];
  bool openedAppSettings = false;
  bool openedLocationSettings = false;

  @override
  Future<String?> pickAndSaveImage(ImageSource source) {
    final handler = onPickImage;
    if (handler != null) return handler(source);
    return Future.value(null);
  }

  @override
  Future<DeviceLocationResult> captureCurrentLocation() {
    final handler = onCaptureLocation;
    if (handler != null) return handler();
    return Future.value(
      DeviceLocationResult(
        latitude: -7.9517,
        longitude: 112.6079,
        accuracyMeters: 12,
        capturedAt: DateTime(2026, 12, 18, 10, 0),
      ),
    );
  }

  @override
  Future<void> deleteLocalImage(String? path) async {
    if (path != null) deletedImages.add(path);
  }

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }
}

class FakeLocalNotificationClient implements LocalNotificationClient {
  final savedTitles = <String>[];

  @override
  Future<void> noteSaved(String title) async => savedTitles.add(title);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows a local notification after a note is saved', (
    tester,
  ) async {
    final notifications = FakeLocalNotificationClient();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => NoteFormScreen(
                    onSave: (_) async {},
                    notificationService: notifications,
                  ),
                ),
              ),
              child: const Text('Buka editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka editor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Catatan UAS');
    await tester.enterText(find.byType(TextFormField).at(1), 'Isi catatan');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(notifications.savedTitles, ['Catatan UAS']);
  });

  testWidgets('saves category, color and pin selection with the note', (
    tester,
  ) async {
    Note? savedNote;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => NoteFormScreen(
                    note: Note(
                      id: 5,
                      title: 'Judul',
                      content: 'Isi catatan',
                      category: 'Kerja',
                      colorIndex: 1,
                      isPinned: true,
                    ),
                    onSave: (note) async => savedNote = note,
                  ),
                ),
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Atur catatan'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Kerja'))
          .selected,
      isTrue,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'Kuliah'));
    await tester.tap(find.byTooltip('Langit'));
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(savedNote?.id, 5);
    expect(savedNote?.category, 'Kuliah');
    expect(savedNote?.colorIndex, 2);
    expect(savedNote?.isPinned, isTrue);
    expect(find.text('Buka'), findsOneWidget);
  });

  testWidgets('editor fits a small screen with keyboard visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: const NoteFormScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('warns before discarding unsaved changes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const NoteFormScreen()),
              ),
              child: const Text('Buka form'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Draft');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Tinggalkan catatan?'), findsOneWidget);
    await tester.tap(find.text('Tetap menulis'));
    await tester.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tinggalkan'));
    await tester.pumpAndSettle();
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('requires a title and note content', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NoteFormScreen()));

    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Judul wajib diisi'), findsOneWidget);
    expect(find.text('Isi wajib diisi'), findsOneWidget);
  });

  testWidgets('shows an error and re-enables save when saving fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NoteFormScreen(
          onSave: (_) async => throw Exception('database unavailable'),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Judul');
    await tester.enterText(find.byType(TextFormField).at(1), 'Isi catatan');
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('Gagal menyimpan catatan: Exception: database unavailable'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.save), findsOneWidget);
    final saveButton = find.ancestor(
      of: find.text('Simpan'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
  });

  testWidgets('stops saving when the database does not respond', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NoteFormScreen(onSave: (_) => Completer<void>().future),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Judul');
    await tester.enterText(find.byType(TextFormField).at(1), 'Isi catatan');
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));

    expect(find.textContaining('Penyimpanan terlalu lama'), findsOneWidget);
    expect(find.byIcon(Icons.save), findsOneWidget);
  });

  testWidgets('saves a valid note and returns to the previous screen', (
    tester,
  ) async {
    Note? savedNote;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      NoteFormScreen(onSave: (note) async => savedNote = note),
                ),
              ),
              child: const Text('Buka form'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Judul');
    await tester.enterText(find.byType(TextFormField).at(1), 'Isi catatan');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(savedNote?.title, 'Judul');
    expect(savedNote?.content, 'Isi catatan');
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('attaches photo and GPS location and saves them with the note', (
    tester,
  ) async {
    Note? savedNote;
    final fakeDevice = FakeDeviceCapabilityClient()
      ..onPickImage = ((source) async =>
          source == ImageSource.camera ? '/tmp/cam_1.jpg' : '/tmp/gal_1.jpg')
      ..onCaptureLocation = (() async => DeviceLocationResult(
        latitude: -7.9517,
        longitude: 112.6079,
        accuracyMeters: 10,
        capturedAt: DateTime(2026, 12, 18, 9, 0),
      ));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => NoteFormScreen(
                    deviceService: fakeDevice,
                    onSave: (note) async => savedNote = note,
                  ),
                ),
              ),
              child: const Text('Buka form'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Observasi Lab');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Pengujian sensor perangkat.',
    );

    await tester.tap(find.text('Kamera'));
    await tester.pumpAndSettle();
    expect(find.text('Foto lampiran'), findsOneWidget);

    await tester.tap(find.text('Lokasi GPS'));
    await tester.pumpAndSettle();
    expect(find.textContaining('-7.95170, 112.60790'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(savedNote?.imagePath, '/tmp/cam_1.jpg');
    expect(savedNote?.latitude, -7.9517);
    expect(savedNote?.longitude, 112.6079);
    expect(savedNote?.locationLabel, contains('-7.95170'));
  });

  testWidgets('handles permanently denied camera permission gracefully', (
    tester,
  ) async {
    final fakeDevice = FakeDeviceCapabilityClient()
      ..onPickImage = ((_) async => throw const DeviceCapabilityException(
        type: DeviceIssueType.permissionPermanentlyDenied,
        title: 'Izin kamera diblokir',
        message: 'Buka Pengaturan Aplikasi untuk mengaktifkan izin.',
        canOpenAppSettings: true,
      ));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: NoteFormScreen(deviceService: fakeDevice),
      ),
    );

    await tester.tap(find.text('Kamera'));
    await tester.pumpAndSettle();

    expect(find.text('Izin kamera diblokir'), findsOneWidget);
    expect(find.text('Buka Pengaturan'), findsOneWidget);

    await tester.tap(find.text('Buka Pengaturan'));
    await tester.pumpAndSettle();
    expect(fakeDevice.openedAppSettings, isTrue);
  });

  testWidgets('handles disabled GPS service and offers location settings', (
    tester,
  ) async {
    final fakeDevice = FakeDeviceCapabilityClient()
      ..onCaptureLocation = (() async => throw const DeviceCapabilityException(
        type: DeviceIssueType.serviceDisabled,
        title: 'Layanan GPS nonaktif',
        message: 'Aktifkan layanan lokasi pada perangkat.',
        canOpenLocationSettings: true,
      ));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: NoteFormScreen(deviceService: fakeDevice),
      ),
    );

    await tester.tap(find.text('Lokasi GPS'));
    await tester.pumpAndSettle();

    expect(find.text('Layanan GPS nonaktif'), findsOneWidget);
    await tester.tap(find.text('Aktifkan GPS'));
    await tester.pumpAndSettle();
    expect(fakeDevice.openedLocationSettings, isTrue);
  });

  testWidgets('auto-attaches location and fits small screen with keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final fakeDevice = FakeDeviceCapabilityClient()
      ..onPickImage = ((_) async => '/tmp/gal_small.jpg');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: NoteFormScreen(
          deviceService: fakeDevice,
          autoAttachLocation: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('-7.95170, 112.60790'), findsOneWidget);

    await tester.ensureVisible(find.text('Galeri'));
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();

    expect(find.text('Foto lampiran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removes photo and GPS attachments cleanly', (tester) async {
    Note? savedNote;
    final fakeDevice = FakeDeviceCapabilityClient();
    await tester.pumpWidget(
      MaterialApp(
        home: NoteFormScreen(
          note: Note(
            id: 9,
            title: 'Catatan lama',
            content: 'Isi lama',
            imagePath: '/tmp/old.jpg',
            latitude: -7.95,
            longitude: 112.60,
            locationLabel: 'GPS (-7.95000, 112.60000 · ±8 m)',
          ),
          deviceService: fakeDevice,
          onSave: (note) async => savedNote = note,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Hapus foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus lokasi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(savedNote?.imagePath, isNull);
    expect(savedNote?.latitude, isNull);
    expect(savedNote?.longitude, isNull);
    expect(fakeDevice.deletedImages, contains('/tmp/old.jpg'));
  });
}
