import 'package:buddy/src/app_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const api = 'https://preview.decillionai.com';

  test('with no MESSENGER_BASE_URL the gateway is beside the API (web, same origin)', () {
    expect(resolveMessengerBaseUrl(api, configured: ''), api);
    expect(resolveMessengerBaseUrl(api, configured: '   '), api);
  });

  test('a native build can point the gateway at the Buddy container', () {
    expect(resolveMessengerBaseUrl(api, configured: 'https://aseman-vuri.onrender.com'), 'https://aseman-vuri.onrender.com');
    expect(resolveMessengerBaseUrl(api, configured: 'https://aseman-vuri.onrender.com/'), 'https://aseman-vuri.onrender.com');
  });

  test('same-origin falls back to the API outside the browser', () {
    expect(resolveMessengerBaseUrl(api, configured: 'same-origin'), api);
  });
}
