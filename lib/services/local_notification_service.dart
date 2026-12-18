import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

abstract interface class LocalNotificationClient {
  Future<void> noteSaved(String title);
}

/// Menampilkan notifikasi lokal setelah catatan berhasil disimpan.
class LocalNotificationService implements LocalNotificationClient {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static final LocalNotificationService instance = LocalNotificationService();
  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool?>? _initialization;

  Future<bool?> _initialize() => _initialization ??= _plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  @override
  Future<void> noteSaved(String title) async {
    // Fitur ini digunakan pada ponsel; abaikan platform desktop dan test host.
    if (!Platform.isAndroid && !Platform.isIOS) return;

    try {
      await _initialize();
      final bool? granted;
      if (Platform.isAndroid) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      } else {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: false, sound: true);
      }
      if (granted == false) return;

      await _plugin.show(
        1001,
        'Catatan berhasil disimpan',
        title,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'catatan_harian',
            'Aktivitas Catatan',
            channelDescription: 'Pemberitahuan saat catatan berhasil disimpan',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(presentSound: true),
        ),
      );
    } catch (error, stackTrace) {
      // Kegagalan izin/notifikasi tidak boleh membatalkan penyimpanan catatan.
      debugPrint(
        'Notifikasi lokal tidak dapat ditampilkan: $error\n$stackTrace',
      );
    }
  }
}
