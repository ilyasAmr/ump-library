import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ump_library/cloud.dart';
import 'package:ump_library/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Deployment and app target only the Library project', () {
    final aliases = jsonDecode(File('.firebaserc').readAsStringSync());
    final config = jsonDecode(File('firebase.json').readAsStringSync());
    expect(aliases['projects'], {'default': 'ump-library-1a356'});
    expect(LibraryCloud.project, aliases['projects']['default']);
    expect(config['auth']['providers'], {'emailPassword': true});
    expect(config['firestore']['database'], '(default)');
    expect(
      Uri.parse(LibraryCloud.databaseUrl).host,
      '${config['database']['instance']}.europe-west1.firebasedatabase.app',
    );
    final file = File('android/app/google-services.json');
    if (file.existsSync()) {
      final android = jsonDecode(file.readAsStringSync());
      expect(android['project_info']['project_id'], LibraryCloud.project);
      expect(android['project_info']['firebase_url'], LibraryCloud.databaseUrl);
      expect(
        android['client'].any(
          (c) =>
              c['client_info']['mobilesdk_app_id'] == LibraryCloud.appId &&
              c['client_info']['android_client_info']['package_name'] ==
                  'com.example.ump_library',
        ),
        true,
      );
    }
  });
  test(
    'A stale cloud session cannot unlock local data without Firebase Auth',
    () async {
      SharedPreferences.setMockInitialValues({
        'session': 'firebase:old',
        'data:firebase:old': '{"name":"Private"}',
        'data:reader@example.org': '{"name":"Local"}',
      });
      final store = Library();
      await store.init();
      expect(store.user, isNull);
      expect(store.p, isEmpty);
      expect(store.onlineAccount, false);
      expect(
        store.disk.getString('data:reader@example.org'),
        '{"name":"Local"}',
      );
      expect(store.disk.containsKey('data:firebase:old'), true);
    },
  );
}
