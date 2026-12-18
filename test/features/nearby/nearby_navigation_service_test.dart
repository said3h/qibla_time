import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qibla_time/features/nearby/models/nearby_place.dart';
import 'package:qibla_time/features/nearby/services/nearby_navigation_service.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('builds external map candidates with encoded coordinates and label', () {
    const service = NearbyNavigationService();
    const place = NearbyPlace(
      id: 'node/1',
      category: NearbyPlaceCategory.mosque,
      latitude: 38.3456789,
      longitude: -0.4812345,
      source: 'OpenStreetMap',
      name: 'Alicante Central Mosque',
    );

    final uris = service.buildDirectionUris(place);
    final values = uris.map((uri) => uri.toString()).toList();

    expect(
        values,
        contains(
            'geo:38.345679,-0.481235?q=38.345679,-0.481235(Alicante%20Central%20Mosque)'));
    expect(
      values,
      contains(
          'https://www.google.com/maps/dir/?api=1&destination=38.345679,-0.481235'),
    );
    expect(
      values,
      contains(
          'https://www.openstreetmap.org/?mlat=38.345679&mlon=-0.481235#map=17/38.345679/-0.481235'),
    );
  });

  test('uses an https Apple Maps link on iOS', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    const service = NearbyNavigationService();
    const place = NearbyPlace(
      id: 'node/1',
      category: NearbyPlaceCategory.mosque,
      latitude: 38.3456789,
      longitude: -0.4812345,
      source: 'OpenStreetMap',
      name: 'Alicante Central Mosque',
    );

    final values = service.buildDirectionUris(place).map((uri) => uri.toString());

    expect(
      values,
      contains(
          'https://maps.apple.com/?daddr=38.345679,-0.481235&q=Alicante%20Central%20Mosque'),
    );
    expect(values, isNot(contains(startsWith('http://maps.apple.com/'))));
    // No network target may fall back to plain http. The 'geo:' scheme is a
    // platform URI handler, not a remote endpoint, so it is left untouched.
    for (final value in values) {
      expect(value, isNot(startsWith('http://')),
          reason: 'map targets must not use plain http');
    }
  });

  test('does not offer an Apple Maps link outside iOS', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const service = NearbyNavigationService();
    const place = NearbyPlace(
      id: 'node/1',
      category: NearbyPlaceCategory.mosque,
      latitude: 38.3456789,
      longitude: -0.4812345,
      source: 'OpenStreetMap',
      name: 'Alicante Central Mosque',
    );

    final values = service.buildDirectionUris(place).map((uri) => uri.toString());

    expect(values, isNot(contains(startsWith('https://maps.apple.com/'))));
  });
}
