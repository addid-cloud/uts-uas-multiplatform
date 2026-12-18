import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

/// Kategori kendala saat mengakses kemampuan perangkat mobile.
enum DeviceIssueType {
  permissionDenied,
  permissionPermanentlyDenied,
  serviceDisabled,
  unavailable,
  timeout,
  unknown,
}

/// Pengecualian terstruktur untuk kegagalan izin, layanan, atau perangkat keras.
class DeviceCapabilityException implements Exception {
  final DeviceIssueType type;
  final String title;
  final String message;
  final bool canOpenAppSettings;
  final bool canOpenLocationSettings;

  const DeviceCapabilityException({
    required this.type,
    required this.title,
    required this.message,
    this.canOpenAppSettings = false,
    this.canOpenLocationSettings = false,
  });

  @override
  String toString() => '$title: $message';
}

/// Hasil pembacaan koordinat GPS perangkat.
class DeviceLocationResult {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime capturedAt;

  const DeviceLocationResult({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
  });

  String get label =>
      'GPS (${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)} · ±${accuracyMeters.round()} m)';
}

/// Abstraksi akses kamera, galeri, file lokal, dan lokasi GPS perangkat.
abstract class DeviceCapabilityClient {
  Future<String?> pickAndSaveImage(ImageSource source);

  Future<DeviceLocationResult> captureCurrentLocation();

  Future<void> deleteLocalImage(String? path);

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

/// Implementasi nyata [DeviceCapabilityClient] untuk perangkat mobile.
class DeviceCapabilityService implements DeviceCapabilityClient {
  DeviceCapabilityService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  static final DeviceCapabilityService instance = DeviceCapabilityService();
  final ImagePicker _imagePicker;

  @override
  Future<String?> pickAndSaveImage(ImageSource source) async {
    await _ensureMediaPermission(source);

    final XFile? picked;
    try {
      picked = await _imagePicker
          .pickImage(
            source: source,
            imageQuality: 85,
            maxWidth: 1600,
            requestFullMetadata: false,
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const DeviceCapabilityException(
        type: DeviceIssueType.timeout,
        title: 'Akses media terlalu lama',
        message:
            'Pengambilan gambar melewati batas waktu. Silakan coba kembali.',
      );
    } on PlatformException catch (error) {
      throw _mapMediaPlatformException(error, source);
    } catch (error) {
      throw DeviceCapabilityException(
        type: DeviceIssueType.unknown,
        title: 'Gagal mengakses media',
        message: 'Tidak dapat memproses gambar dari perangkat: $error',
      );
    }

    if (picked == null) return null;

    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory(p.join(docsDir.path, 'note_photos'));
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }
      final ext = p.extension(picked.path).isNotEmpty
          ? p.extension(picked.path)
          : '.jpg';
      final fileName = 'note_${DateTime.now().millisecondsSinceEpoch}$ext';
      final targetPath = p.join(photosDir.path, fileName);
      final savedFile = await File(picked.path).copy(targetPath);
      return savedFile.path;
    } on FileSystemException catch (error) {
      throw DeviceCapabilityException(
        type: DeviceIssueType.unknown,
        title: 'Gagal menyimpan berkas foto',
        message: 'Berkas foto tidak dapat disalin ke penyimpanan lokal: $error',
      );
    }
  }

  Future<void> _ensureMediaPermission(ImageSource source) async {
    if (source == ImageSource.camera) {
      var status = await ph.Permission.camera.status;
      if (status.isDenied || status.isRestricted) {
        status = await ph.Permission.camera.request();
      }
      if (status.isPermanentlyDenied) {
        throw const DeviceCapabilityException(
          type: DeviceIssueType.permissionPermanentlyDenied,
          title: 'Izin kamera diblokir',
          message:
              'Izin kamera ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan akses kamera.',
          canOpenAppSettings: true,
        );
      }
      if (!status.isGranted && !status.isLimited) {
        throw const DeviceCapabilityException(
          type: DeviceIssueType.permissionDenied,
          title: 'Izin kamera ditolak',
          message:
              'Aplikasi membutuhkan izin kamera untuk mengambil foto lampiran catatan.',
        );
      }
      return;
    }

    // Untuk galeri: Android 13+ memakai izin photos (READ_MEDIA_IMAGES) atau photo picker.
    if (Platform.isAndroid || Platform.isIOS) {
      var status = await ph.Permission.photos.status;
      if (status.isDenied) {
        status = await ph.Permission.photos.request();
      }
      if (status.isPermanentlyDenied) {
        throw const DeviceCapabilityException(
          type: DeviceIssueType.permissionPermanentlyDenied,
          title: 'Izin galeri diblokir',
          message:
              'Izin akses foto/galeri ditolak permanen. Aktifkan izin melalui Pengaturan Aplikasi.',
          canOpenAppSettings: true,
        );
      }
      if (!status.isGranted && !status.isLimited) {
        throw const DeviceCapabilityException(
          type: DeviceIssueType.permissionDenied,
          title: 'Izin galeri ditolak',
          message:
              'Aplikasi membutuhkan izin galeri untuk memilih foto dari perangkat Anda.',
        );
      }
    }
  }

  DeviceCapabilityException _mapMediaPlatformException(
    PlatformException error,
    ImageSource source,
  ) {
    final code = error.code.toLowerCase();
    if (code.contains('camera_access_denied') ||
        code.contains('photo_access_denied')) {
      return DeviceCapabilityException(
        type: DeviceIssueType.permissionDenied,
        title: source == ImageSource.camera
            ? 'Izin kamera ditolak'
            : 'Izin galeri ditolak',
        message:
            'Akses ${source == ImageSource.camera ? 'kamera' : 'galeri'} ditolak oleh sistem atau pengguna.',
        canOpenAppSettings: true,
      );
    }
    if (code.contains('no_available_camera')) {
      return const DeviceCapabilityException(
        type: DeviceIssueType.unavailable,
        title: 'Kamera tidak tersedia',
        message:
            'Perangkat tidak memiliki kamera yang aktif. Coba pilih foto melalui Galeri.',
      );
    }
    return DeviceCapabilityException(
      type: DeviceIssueType.unknown,
      title: 'Gagal mengakses media',
      message: error.message ?? error.code,
    );
  }

  @override
  Future<DeviceLocationResult> captureCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const DeviceCapabilityException(
          type: DeviceIssueType.serviceDisabled,
          title: 'Layanan GPS nonaktif',
          message:
              'Aktifkan layanan lokasi (GPS) pada perangkat agar koordinat catatan dapat direkam.',
          canOpenLocationSettings: true,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const DeviceCapabilityException(
          type: DeviceIssueType.permissionDenied,
          title: 'Izin lokasi ditolak',
          message:
              'Aplikasi membutuhkan izin lokasi untuk menyematkan koordinat GPS pada catatan.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw const DeviceCapabilityException(
          type: DeviceIssueType.permissionPermanentlyDenied,
          title: 'Izin lokasi diblokir',
          message:
              'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi untuk mengizinkan akses lokasi.',
          canOpenAppSettings: true,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      ).timeout(const Duration(seconds: 18));

      return DeviceLocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        capturedAt: position.timestamp,
      );
    } on DeviceCapabilityException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const DeviceCapabilityException(
        type: DeviceIssueType.serviceDisabled,
        title: 'Layanan GPS nonaktif',
        message:
            'Layanan lokasi dimatikan. Aktifkan GPS perangkat lalu coba lagi.',
        canOpenLocationSettings: true,
      );
    } on PermissionDeniedException {
      throw const DeviceCapabilityException(
        type: DeviceIssueType.permissionDenied,
        title: 'Izin lokasi ditolak',
        message:
            'Akses lokasi tidak diizinkan. Berikan izin lokasi untuk melanjutkan.',
      );
    } on TimeoutException {
      throw const DeviceCapabilityException(
        type: DeviceIssueType.timeout,
        title: 'Sinyal GPS lambat',
        message:
            'Pengambilan lokasi melewati batas waktu 18 detik. Pastikan sinyal GPS tersedia lalu coba lagi.',
      );
    } catch (error) {
      throw DeviceCapabilityException(
        type: DeviceIssueType.unknown,
        title: 'Lokasi tidak tersedia',
        message: 'Gagal membaca koordinat GPS perangkat: $error',
      );
    }
  }

  @override
  Future<void> deleteLocalImage(String? imagePath) async {
    if (imagePath == null || imagePath.trim().isEmpty) return;
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Abaikan jika berkas sudah tidak ada atau tidak dapat diakses.
    }
  }

  @override
  Future<bool> openAppSettings() => ph.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
