/* mobile_apps\coffee_shop_simulator\lib\config\api_config.dart */

class ApiConfig {
  static const String _defaultBaseUrl =
      'https://backend-coffeeshopsimulator.vercel.app/api';

  static String get baseUrl {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    final raw = envUrl.isNotEmpty ? envUrl : _defaultBaseUrl;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }
}
