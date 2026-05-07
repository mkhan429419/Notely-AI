import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static late String apiBaseUrl;
  static late String mongodbUri;
  static late String jwtSecret;
  static late String jwtExpiresIn;
  static late String corsOrigin;
  static late bool devReturnResetToken;
  static late String gmailUser;
  static late String gmailAppPassword;
  static late int port;
  static late String geminiApiKey;

  static Future<void> initialize() async {
    await dotenv.load(fileName: '.env');

    apiBaseUrl = dotenv.env['PUBLIC_API_BASE_URL'] ?? 'http://127.0.0.1:3000';
    mongodbUri = dotenv.env['MONGODB_URI'] ?? '';
    jwtSecret = dotenv.env['JWT_SECRET'] ?? '';
    jwtExpiresIn = dotenv.env['JWT_EXPIRES_IN'] ?? '7d';
    corsOrigin = dotenv.env['CORS_ORIGIN'] ?? '*';
    devReturnResetToken = dotenv.env['DEV_RETURN_RESET_TOKEN']?.toLowerCase() == 'true';
    gmailUser = dotenv.env['GMAIL_USER'] ?? '';
    gmailAppPassword = dotenv.env['GMAIL_APP_PASSWORD'] ?? '';
    port = int.tryParse(dotenv.env['PORT'] ?? '3000') ?? 3000;
    geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  }
}
