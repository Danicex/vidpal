import 'package:clerk_flutter/clerk_flutter.dart';

import '../config/app_config.dart';
import 'api_client.dart';

/// The shared API client. Set up once at startup, then used anywhere.
late ApiClient api;

void setUpServices(ClerkAuthState auth) {
  api = ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    // Clerk keeps the session on the device and hands out fresh tokens.
    getToken: () async => (await auth.sessionToken()).jwt,
  );
}
