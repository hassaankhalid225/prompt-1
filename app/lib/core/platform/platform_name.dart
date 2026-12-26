import 'package:flutter/foundation.dart';

/// web, android, ios or another system.
String get platformName =>
    kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase();
