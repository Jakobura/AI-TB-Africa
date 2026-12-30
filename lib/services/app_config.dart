import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'TBAI Africa';

  static bool get isDesktopLike =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  static const int modelInputSize = 224;
  static const double positiveThreshold = 0.5;
}
