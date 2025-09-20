# Hướng dẫn cấu hình Google OAuth với Appwrite

## 1. Cấu hình Google Cloud Console

### Bước 1: Tạo project trong Google Cloud Console
1. Truy cập [Google Cloud Console](https://console.cloud.google.com/)
2. Tạo project mới hoặc chọn project hiện có
3. Kích hoạt Google+ API

### Bước 2: Tạo OAuth 2.0 credentials
1. Vào **APIs & Services** → **Credentials**
2. Nhấn **Create Credentials** → **OAuth 2.0 Client IDs**
3. Chọn **Web application**
4. Thêm **Authorized redirect URIs**:
   ```
   https://[YOUR_APPWRITE_DOMAIN]/v1/account/sessions/oauth2/google/callback
   ```
   Ví dụ: `https://fra.cloud.appwrite.io/v1/account/sessions/oauth2/google/callback`

### Bước 3: Lấy thông tin credentials
- **Client ID**: Copy và lưu lại
- **Client Secret**: Copy và lưu lại

## 2. Cấu hình Appwrite Console

### Bước 1: Thêm Google Provider
1. Truy cập Appwrite Console
2. Vào project của bạn
3. Vào **Auth** → **Providers**
4. Nhấn **Add Provider** → **Google**

### Bước 2: Cấu hình Google Provider
1. **Provider Name**: `google`
2. **Client ID**: Dán Client ID từ Google Cloud Console
3. **Client Secret**: Dán Client Secret từ Google Cloud Console
4. **Enabled**: Bật ON

### Bước 3: Cấu hình Redirect URLs
1. Vào **Auth** → **Settings**
2. Thêm **Redirect URLs**:
   ```
   https://your-domain.com/auth/success
   https://your-domain.com/auth/failure
   ```
   Thay `your-domain.com` bằng domain thật của bạn

## 3. Cập nhật code ứng dụng

### Bước 1: Cập nhật URLs trong AppwriteService
Mở file `lib/helper/appwrite_service.dart` và thay đổi:

```dart
final session = await account.createOAuth2Session(
  provider: OAuthProvider.google,
  success: 'https://your-domain.com/auth/success', // Thay bằng domain thật
  failure: 'https://your-domain.com/auth/failure',   // Thay bằng domain thật
);
```

### Bước 2: Cấu hình Android (nếu cần)
Thêm vào `android/app/src/main/AndroidManifest.xml`:

```xml
<activity
    android:name=".MainActivity"
    android:exported="true"
    android:launchMode="singleTop"
    android:theme="@style/LaunchTheme">
    <intent-filter>
        <action android:name="android.intent.action.MAIN"/>
        <category android:name="android.intent.category.LAUNCHER"/>
    </intent-filter>
    <intent-filter android:autoVerify="true">
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data android:scheme="https" android:host="your-domain.com" />
    </intent-filter>
</activity>
```

### Bước 3: Cấu hình iOS (nếu cần)
Thêm vào `ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLName</key>
        <string>google-oauth</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>https</string>
        </array>
    </dict>
</array>
```

## 4. Test chức năng

### Bước 1: Chạy ứng dụng
```bash
flutter run
```

### Bước 2: Test đăng nhập Google
1. Nhấn nút "Login with Google"
2. Sẽ mở trình duyệt để đăng nhập Google
3. Sau khi đăng nhập thành công, sẽ quay về ứng dụng

## 5. Troubleshooting

### Lỗi thường gặp:

1. **"Invalid redirect URI"**
   - Kiểm tra redirect URI trong Google Cloud Console
   - Đảm bảo URI khớp với cấu hình Appwrite

2. **"Client ID not found"**
   - Kiểm tra Client ID trong Appwrite Console
   - Đảm bảo đã enable Google provider

3. **"Domain not authorized"**
   - Thêm domain vào Authorized domains trong Google Cloud Console
   - Kiểm tra redirect URLs trong Appwrite

### Debug:
- Kiểm tra console logs để xem lỗi chi tiết
- Sử dụng browser developer tools để debug OAuth flow

## 6. Lưu ý quan trọng

- **Domain thật**: Phải sử dụng domain thật, không thể dùng localhost
- **HTTPS**: Redirect URLs phải sử dụng HTTPS
- **Testing**: Có thể test trên localhost với domain giả lập
- **Production**: Phải cấu hình domain thật cho production

## 7. Ví dụ URLs

### Development:
```
https://localhost:3000/auth/success
https://localhost:3000/auth/failure
```

### Production:
```
https://yourapp.com/auth/success
https://yourapp.com/auth/failure
```

### Appwrite Callback:
```
https://fra.cloud.appwrite.io/v1/account/sessions/oauth2/google/callback
```
