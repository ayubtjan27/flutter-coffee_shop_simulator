/* mobile_apps\coffee_shop_simulator\lib\config\api_config.dart */
import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiConfig {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3100/api';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:3100/api';
    }
    return 'http://localhost:3100/api';
  }
}