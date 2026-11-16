import 'package:shared_preferences/shared_preferences.dart';

import 'opened_storage.dart';
import 'shared_prefs_storage.dart';

/// On the web, data stays in the browser's local storage.
Future<OpenedStorage> openPlatformStorage() async =>
    OpenedStorage(SharedPrefsStorage(await SharedPreferences.getInstance()));
