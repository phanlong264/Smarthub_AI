import 'package:appwrite/models.dart' as models;
import 'appwrite_service.dart';

class AppwriteOAuthService {
  static final AppwriteOAuthService instance = AppwriteOAuthService._internal();
  
  AppwriteOAuthService._internal();

  // ...existing code...

  /// Demo: Lắng nghe callback từ OAuth (không sử dụng)
  Stream<models.Session?> get onOAuthCallback {
    // Demo: Trả về stream rỗng
    return Stream.empty();
  }

  /// Demo: Xử lý callback từ OAuth (không sử dụng)
  Future<models.Session?> handleOAuthCallback(String url) async {
    // Demo: Trả về null
    return null;
  }

  /// Demo: Đăng xuất
  Future<void> signOut() async {
    try {
      await AppwriteService.instance.logout();
    } catch (e) {
      print('Demo OAuth signout error: $e');
    }
  }
}