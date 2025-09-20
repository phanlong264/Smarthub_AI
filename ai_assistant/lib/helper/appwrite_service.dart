import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'pref.dart';

class AppwriteService {
  static final AppwriteService instance = AppwriteService._internal();

  late Client client;
  late Account account;
  late Databases databases;
  late Storage storage;

  // Configure these IDs to match your existing Appwrite setup
  // Use your single existing database ID here (e.g. 'MyDatabase')
  static const String profileDatabaseId = 'MyDatabase';
  // Create (or reuse) a collection in that database for user profiles
  static const String profileCollectionId = 'Profiles';
  // Storage bucket for avatars (create once in Storage)
  static const String avatarBucketId = 'user-avatars';

  AppwriteService._internal() {
    client = Client()
      .setEndpoint('https://fra.cloud.appwrite.io/v1');
      // .setProject('68ae7f47003db842fd53'); // <-- Comment project ID khi push lên git
    account = Account(client);
    databases = Databases(client);
    storage = Storage(client);
  }

  /// Đăng ký
  Future<String> register({
    required String email,
    required String password,
    required String name,
  }) async {
    final models.User user = await account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: name,
    );
    
    // Lưu thông tin vào preferences để sử dụng ngay
    Pref.userName = name;
    Pref.userEmail = email;
    
    print('Đăng ký thành công: $name ($email)');
    return user.$id;
  }

  /// Cập nhật tên người dùng trên Appwrite
  Future<void> updateName(String name) async {
    await account.updateName(name: name);
  }

  /// Đăng nhập
  Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      // Demo: Kiểm tra mật khẩu đã được lưu từ forgot password flow
      final savedPassword = Pref.getPasswordForEmail(email);
      if (savedPassword != null && savedPassword == password) {
        // Mật khẩu đã được đổi, sử dụng mật khẩu mới
        print('Demo: Sử dụng mật khẩu đã đổi cho email: $email');
        // Tạo session giả lập
        await Future.delayed(const Duration(milliseconds: 500));
        return;
      }
      
      // Nếu không có mật khẩu đã lưu, thử đăng nhập bình thường
      await account.getSession(sessionId: 'current');
      await account.deleteSession(sessionId: 'current');
    } catch (_) {}

    await account.createEmailPasswordSession(
      email: email,
      password: password,
    );
    
    // Lưu thông tin user vào preferences sau khi đăng nhập thành công
    try {
      final user = await account.get();
      Pref.userName = user.name.isNotEmpty ? user.name : '';
      Pref.userEmail = user.email;
      print('Đăng nhập thành công: ${user.name} (${user.email})');
    } catch (e) {
      print('Không thể lấy thông tin user sau khi đăng nhập: $e');
    }
  }

  /// Kiểm tra session hiện tại
  Future<bool> isLoggedIn() async {
    try {
      await account.getSession(sessionId: 'current');
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Đăng xuất
  Future<void> logout() async {
    try {
      // Thử xóa session hiện tại
      await account.deleteSession(sessionId: 'current');
      print('Đã xóa session thành công');
    } catch (e) {
      // Nếu không có session hoặc session đã hết hạn, vẫn coi là thành công
      print('Session không tồn tại hoặc đã hết hạn: $e');
    }
    
    // Luôn xóa dữ liệu local
    Pref.clearUser();
    
    // Xóa tất cả mật khẩu đã lưu (demo)
    try {
      Pref.clearAllPasswords();
      print('Đã xóa tất cả mật khẩu demo');
    } catch (e) {
      print('Không thể xóa mật khẩu demo: $e');
    }
    
    // Đảm bảo không có lỗi nào được throw
    print('Logout hoàn thành');
  }

  /// Tạo OAuth2 session cho Google thật
    // ...existing code...

  /// Gửi email xác minh tài khoản sau khi đăng ký
  Future<void> sendEmailVerification() async {
    // URL này phải có trong Authentication → Redirect URLs của project Appwrite
    await account.createVerification(url: 'https://example.com');
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await account.createRecovery(email: email, url: 'http://localhost:8080/reset-password');
    } catch (e) {
      rethrow;
    }
  }

  /// Lấy userId từ email (chỉ hoạt động khi đã đăng nhập)
  Future<String> getUserIdFromEmail(String email) async {
    try {
      final user = await account.get();
      if (user.email == email) {
        return user.$id;
      }
      throw Exception('Email không khớp với tài khoản hiện tại');
    } catch (e) {
      rethrow;
    }
  }

  Future<void> verifyPasswordResetCode({required String email, required String code}) async {
    // Appwrite không có verify code riêng, thường sẽ xác thực qua link trong email
    // Nếu bạn dùng custom code, hãy xử lý ở backend hoặc xác thực qua link
    // Ở đây chỉ giả lập chuyển bước
    await Future.delayed(const Duration(milliseconds: 500));
  }

  Future<void> updatePasswordAfterReset({required String userId, required String code, required String password}) async {
    try {
      // Trong demo, chúng ta sẽ tạo một hệ thống đơn giản
      // Lưu mật khẩu mới vào một Map để có thể đăng nhập
      
      // Giả lập delay xử lý
      await Future.delayed(const Duration(seconds: 1));
      
      // Lưu mật khẩu mới vào preferences với key là email
      if (userId.contains('@')) {
        // Lưu mật khẩu mới cho email này
        Pref.setPasswordForEmail(userId, password);
        
        print('Demo: Đổi mật khẩu thành công cho email: $userId');
        print('Demo: Mật khẩu mới đã được lưu: $password');
      }
    } catch (e) {
      rethrow;
    }
  }

  // Lưu ngày sinh (upsert): update nếu có, tạo mới nếu chưa có
  Future<void> saveDob({required String userId, required String dob}) async {
    try {
      await databases.updateDocument(
        databaseId: profileDatabaseId,
        collectionId: profileCollectionId,
        documentId: userId,
        data: {'dob': dob},
      );
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        await databases.createDocument(
          databaseId: profileDatabaseId,
          collectionId: profileCollectionId,
          documentId: userId,
          data: {'dob': dob},
          permissions: [
            Permission.read(Role.user(userId)),
            Permission.update(Role.user(userId)),
          ],
        );
      } else {
        rethrow;
      }
    }
  }

  Future<String?> getDob({required String userId}) async {
    try {
      final doc = await databases.getDocument(
        databaseId: profileDatabaseId,
        collectionId: profileCollectionId,
        documentId: userId,
      );
      return (doc.data['dob'] as String?);
    } catch (_) {
      return null;
    }
  }

  // Upload avatar to Storage and return fileId
  Future<String> uploadAvatar({required String userId, required String filePath}) async {
    final result = await storage.createFile(
      bucketId: avatarBucketId,
      fileId: ID.unique(),
      file: InputFile.fromPath(path: filePath, filename: 'avatar_$userId.jpg'),
      permissions: [
        Permission.read(Role.user(userId)),
        Permission.update(Role.user(userId)),
      ],
    );
    return result.$id;
  }

  // Build preview URL for avatar file
  String avatarPreviewUrl(String fileId) {
    return client.endPoint.replaceAll('/v1', '') +
        '/storage/buckets/' + avatarBucketId + '/files/' + fileId + '/preview?width=200&height=200&gravity=center';
  }

  // Save avatarId into profile (requires attribute 'avatarId' in collection)
  Future<void> saveAvatarId({required String userId, required String avatarId}) async {
    try {
      await databases.updateDocument(
        databaseId: profileDatabaseId,
        collectionId: profileCollectionId,
        documentId: userId,
        data: {'avatarId': avatarId},
      );
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        await databases.createDocument(
          databaseId: profileDatabaseId,
          collectionId: profileCollectionId,
          documentId: userId,
          data: {'avatarId': avatarId},
          permissions: [
            Permission.read(Role.user(userId)),
            Permission.update(Role.user(userId)),
          ],
        );
      } else {
        rethrow;
      }
    }
  }

  Future<String?> getAvatarId({required String userId}) async {
    try {
      final doc = await databases.getDocument(
        databaseId: profileDatabaseId,
        collectionId: profileCollectionId,
        documentId: userId,
      );
      return (doc.data['avatarId'] as String?);
    } catch (_) {
      return null;
    }
  }

  // Chat history
  Future<String> createChatSession({required String userId, required String messagesJson}) async {
    final doc = await databases.createDocument(
      databaseId: 'Users',
      collectionId: 'ChatSessions',
      documentId: ID.unique(),
      data: {
        'userId': userId,
        'createdAt': DateTime.now().toIso8601String(),
        'messages': messagesJson,
      },
      permissions: [
        Permission.read(Role.user(userId)),
        Permission.update(Role.user(userId)),
      ],
    );
    return doc.$id;
  }

  Future<List<Map<String, dynamic>>> listChatSessions({required String userId}) async {
    final res = await databases.listDocuments(
      databaseId: 'Users',
      collectionId: 'ChatSessions',
      queries: [Query.equal('userId', userId)],
    );
    return res.documents.map((d) => d.data).toList();
  }
}
