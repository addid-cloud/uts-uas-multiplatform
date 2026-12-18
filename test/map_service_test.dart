import 'package:flutter_test/flutter_test.dart';
import 'package:uts/services/map_service.dart';

void main() {
  test('creates a Google Maps URL with the saved coordinates', () async {
    Uri? openedUri;
    final service = MapService(
      launch: (uri) async {
        openedUri = uri;
        return true;
      },
    );

    final opened = await service.openLocation(-7.9517, 112.6079);

    expect(opened, isTrue);
    expect(openedUri?.host, 'www.google.com');
    expect(openedUri?.path, '/maps/search/');
    expect(openedUri?.queryParameters['api'], '1');
    expect(openedUri?.queryParameters['query'], '-7.9517,112.6079');
  });
}
