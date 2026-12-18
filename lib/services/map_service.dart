import 'package:url_launcher/url_launcher.dart';

/// Membuka koordinat catatan pada aplikasi atau situs peta digital.
class MapService {
  MapService({Future<bool> Function(Uri uri)? launch})
    : _launch = launch ?? _launchExternal;

  static final MapService instance = MapService();
  final Future<bool> Function(Uri uri) _launch;

  static Future<bool> _launchExternal(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  Uri locationUri(double latitude, double longitude) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': '$latitude,$longitude'},
  );

  Future<bool> openLocation(double latitude, double longitude) =>
      _launch(locationUri(latitude, longitude));
}
