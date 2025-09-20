# Hướng dẫn cấu hình Google Sign-In với Appwrite OAuth

## Cách hoạt động

Ứng dụng sử dụng Appwrite OAuth để đăng nhập Google thay vì Google Sign-In SDK. Khi người dùng nhấn "Login with Google", ứng dụng sẽ:

1. Mở trình duyệt với URL OAuth của Appwrite
2. Người dùng đăng nhập Google trong trình duyệt
3. Appwrite xử lý OAuth và redirect về ứng dụng qua deep link
4. Ứng dụng nhận callback và tạo session

## Bước 1: Cấu hình Appwrite

1. Vào [Appwrite Console](https://cloud.appwrite.io/)
2. Chọn project của bạn
3. Vào **Authentication** > **Providers**
4. Bật **Google** provider
5. Thêm **Client ID** và **Client Secret** từ Google Cloud Console
6. Thêm redirect URL: `aiassistant://login/success` và `aiassistant://login/failure`
7. **Quan trọng**: Đảm bảo project ID và endpoint URL khớp với cấu hình trong code

## Bước 2: Cấu hình Google Cloud Console

1. Truy cập [Google Cloud Console](https://console.cloud.google.com/)
2. Tạo hoặc chọn dự án
3. Vào **APIs & Services** > **Credentials**
4. Tạo **OAuth 2.0 Client ID** cho **Web application**
5. Thêm **Authorized redirect URIs**:
   - `https://fra.cloud.appwrite.io/v1/account/sessions/oauth2/callback/google`
6. Copy **Client ID** và **Client Secret** vào Appwrite

## Bước 3: Cấu hình Deep Link

### Android
Deep link đã được cấu hình trong `android/app/src/main/AndroidManifest.xml`:
```xml
<intent-filter android:autoVerify="true">
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="aiassistant" />
</intent-filter>
```

### iOS
Deep link đã được cấu hình trong `ios/Runner/Info.plist`:
```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLName</key>
        <string>aiassistant</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>aiassistant</string>
        </array>
    </dict>
</array>
```

## Bước 4: Test

1. Chạy `flutter pub get`
2. Build và test trên thiết bị thật
3. Nhấn nút "Login with Google"
4. Đăng nhập trong trình duyệt
5. Kiểm tra ứng dụng nhận callback và đăng nhập thành công

## Các file đã được cập nhật

- `lib/helper/appwrite_oauth_service.dart` - Service xử lý OAuth với Appwrite
- `lib/helper/appwrite_service.dart` - Thêm phương thức tạo OAuth URL
- `lib/screen/login_screen.dart` - Cập nhật nút Google Sign-In
- `pubspec.yaml` - Thêm dependencies: `url_launcher`, `app_links`
- `android/app/src/main/AndroidManifest.xml` - Thêm deep link intent filter
- `ios/Runner/Info.plist` - Thêm URL scheme

## Lưu ý quan trọng

- **Không cần Google Services**: Không cần cài đặt Google Services SDK
- **Không cần SHA-1**: Không cần cấu hình SHA-1 certificate
- **Test trên thiết bị thật**: Deep link hoạt động tốt nhất trên thiết bị thật
- **Redirect URL**: Phải khớp chính xác với cấu hình trong Appwrite

## Troubleshooting

- **Lỗi mở trình duyệt**: Kiểm tra `url_launcher` package
- **Lỗi deep link**: Kiểm tra cấu hình URL scheme
- **Lỗi OAuth**: Kiểm tra Client ID/Secret trong Appwrite
- **Lỗi redirect**: Kiểm tra redirect URL trong Appwrite Console
