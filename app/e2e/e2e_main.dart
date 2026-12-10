// ignore_for_file: invalid_use_of_visible_for_testing_member
// End-to-end harness entrypoint: the real app on an in-memory fake backend,
// already signed in, so a browser test can walk every screen. Build with
//   flutter build web -t e2e/e2e_main.dart --no-web-resources-cdn
// and open it with ?lang=fa or ?lang=en (default: the browser's language).
import 'package:buddy/src/app.dart';
import 'package:buddy/src/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fake_buddy_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final lang = Uri.base.queryParameters['lang'];
  final signedIn = Uri.base.queryParameters['auth'] != 'out';
  SharedPreferences.setMockInitialValues({
    if (signedIn)
      'buddy.session':
          '{"account_id":"00000000000000010000000000000001","handle":"test",'
          '"token":"x","private_key":"","public_key":"",'
          '"home_space_id":"00000000000000010000000000000002"}',
    if (lang != null) 'buddy.theme': '{"locale":"$lang"}',
  });
  runApp(
    BuddyApp(dependencies: AppDependencies.withService(FakeBuddyService())),
  );
}
