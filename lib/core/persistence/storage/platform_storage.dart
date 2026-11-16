/// Opens the right storage for the current platform: SQLite on Android (and
/// other native platforms), browser storage on the web.
library;

export 'platform_storage_web.dart'
    if (dart.library.io) 'platform_storage_native.dart';
