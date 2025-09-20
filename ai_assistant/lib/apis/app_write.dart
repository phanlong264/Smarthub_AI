import 'dart:developer';
import 'package:appwrite/appwrite.dart';
import '../helper/global.dart';

class AppWrite {
  static final _client = Client();
  static final _database = Databases(_client);

  // Khởi tạo Appwrite client
  static void init() {
    _client
        .setEndpoint('https://fra.cloud.appwrite.io/v1') // endpoint server Appwrite
        .setProject('68ae7f47003db842fd53') // Project ID
        .setSelfSigned(status: true); // chỉ dùng true nếu self-signed SSL
  }

  // Lấy API key từ database Appwrite
  static Future<String> getApiKey() async {
    try {
      final d = await _database.getDocument(
        databaseId: 'MyDatabase',
        collectionId: 'ApiKey',
        documentId: 'chatGptKey',
      );

      // lấy field "apiKey" từ document
      apiKey = d.data['apiKey'] as String? ?? '';
      log('API Key loaded: $apiKey');
      return apiKey;
    } catch (e) {
      log('AppWrite getApiKey error: $e');
      return '';
    }
  }
}
