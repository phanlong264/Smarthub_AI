import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:get/get.dart';
import '../helper/appwrite_service.dart';
import '../helper/pref.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  DateTime? _dob;
  String? _avatarUrl;
  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    setState(() => _isLoading = true);
    try {
      // Kiểm tra session trước khi lấy thông tin user
      final isLoggedIn = await AppwriteService.instance.isLoggedIn();
      if (!isLoggedIn) {
        // Nếu không có session, thử lấy thông tin từ preferences
        if (Pref.userName.isNotEmpty || Pref.userEmail.isNotEmpty) {
          _nameController.text = Pref.userName;
          _emailController.text = Pref.userEmail;
          setState(() => _isLoading = false);
          Get.snackbar('Thông báo', 'Đang sử dụng thông tin đã lưu. Vui lòng đăng nhập lại để đồng bộ.');
          return;
        } else {
          Get.snackbar('Lỗi', 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.');
          Get.offAllNamed('/login');
          return;
        }
      }
      
      final user = await AppwriteService.instance.account.get();
      
      // Ưu tiên lấy thông tin từ preferences trước (đã lưu khi đăng ký/đăng nhập)
      _nameController.text = Pref.userName.isNotEmpty ? Pref.userName : (user.name.isNotEmpty ? user.name : '');
      _emailController.text = Pref.userEmail.isNotEmpty ? Pref.userEmail : user.email;
      
      // Cập nhật preferences nếu có thông tin mới từ Appwrite
      if (user.name.isNotEmpty && Pref.userName.isEmpty) {
        Pref.userName = user.name;
      }
      if (Pref.userEmail.isEmpty) {
        Pref.userEmail = user.email;
      }
      
      // Load DOB from database if exists
      try {
        final dobStr = await AppwriteService.instance.getDob(userId: user.$id);
        if (dobStr != null && dobStr.isNotEmpty) {
          final parts = dobStr.split('/');
          if (parts.length == 3) {
            final day = int.tryParse(parts[0]);
            final month = int.tryParse(parts[1]);
            final year = int.tryParse(parts[2]);
            if (day != null && month != null && year != null) {
              _dob = DateTime(year, month, day);
            }
          }
        }
      } catch (_) {}
      
      // Load avatar
      if (Pref.avatarId.isNotEmpty) {
        _avatarUrl = AppwriteService.instance.avatarPreviewUrl(Pref.avatarId);
      } else {
        try {
          final avatarId = await AppwriteService.instance.getAvatarId(userId: user.$id);
          if (avatarId != null && avatarId.isNotEmpty) {
            Pref.avatarId = avatarId;
            _avatarUrl = AppwriteService.instance.avatarPreviewUrl(avatarId);
          }
        } catch (_) {}
      }
    } catch (e) {
      // Nếu lỗi unauthorized, chuyển về đăng nhập
      if (e.toString().contains('unauthorized') || e.toString().contains('401')) {
        Get.snackbar('Lỗi', 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.');
        Get.offAllNamed('/login');
      } else {
        Get.snackbar('Lỗi', 'Không thể tải thông tin người dùng: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      Get.snackbar('Lỗi', 'Vui lòng nhập tên');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = await AppwriteService.instance.account.get();
      
      // Update name
      await AppwriteService.instance.updateName(_nameController.text.trim());
      
      // Update DOB if changed
      if (_dob != null) {
        final dobStr = '${_dob!.day}/${_dob!.month}/${_dob!.year}';
        await AppwriteService.instance.saveDob(userId: user.$id, dob: dobStr);
      }
      
      // Update preferences
      Pref.userName = _nameController.text.trim();
      Pref.userEmail = _emailController.text.trim();
      
      setState(() => _isEditing = false);
      Get.snackbar('Thành công', 'Thông tin đã được cập nhật');
    } catch (e) {
      Get.snackbar('Lỗi', 'Không thể cập nhật thông tin: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAvatar() async {
    final ImagePicker picker = ImagePicker();
    final XFile? file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      setState(() => _isLoading = true);
      try {
        final user = await AppwriteService.instance.account.get();
        final fileId = await AppwriteService.instance.uploadAvatar(userId: user.$id, filePath: file.path);
        Pref.avatarId = fileId;
        try { 
          await AppwriteService.instance.saveAvatarId(userId: user.$id, avatarId: fileId); 
        } catch (_) {}
        setState(() {
          _avatarUrl = AppwriteService.instance.avatarPreviewUrl(fileId);
        });
        Get.snackbar('Thành công', 'Ảnh đại diện đã được cập nhật');
      } catch (e) {
        Get.snackbar('Lỗi', 'Không thể cập nhật ảnh đại diện: $e');
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _dob) {
      setState(() => _dob = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hồ sơ cá nhân'),
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.blue,
        elevation: 1,
        actions: [
          if (_isEditing)
            TextButton(
              onPressed: _isLoading ? null : _saveProfile,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Lưu', style: TextStyle(color: Colors.blue)),
            )
          else
            IconButton(
              onPressed: () => setState(() => _isEditing = true),
              icon: const Icon(Icons.edit),
            ),
        ],
      ),
      body: _isLoading && !_isEditing
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Avatar Section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[800] : Colors.grey[50],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.grey[700]! : Colors.grey[200]!,
                      ),
                    ),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 50,
                              backgroundColor: isDark ? Colors.grey[700] : Colors.grey[300],
                              backgroundImage: _avatarUrl != null
                                  ? NetworkImage(_avatarUrl!)
                                  : null,
                              child: _avatarUrl == null
                                  ? Icon(
                                      Icons.person,
                                      size: 50,
                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                    )
                                  : null,
                            ),
                            if (_isEditing)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _pickAvatar,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.blue,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _nameController.text.isNotEmpty ? _nameController.text : 'Chưa có tên',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _emailController.text,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Personal Information Section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[800] : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.grey[700]! : Colors.grey[200]!,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thông tin cá nhân',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 20),
                        
                        // Name Field
                        TextFormField(
                          controller: _nameController,
                          enabled: _isEditing,
                          decoration: InputDecoration(
                            labelText: 'Họ và tên',
                            prefixIcon: Icon(
                              Icons.person_outline,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: isDark ? Colors.grey[700] : Colors.grey[50],
                          ),
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Email Field (Read-only)
                        TextFormField(
                          controller: _emailController,
                          enabled: false,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(
                              Icons.email_outlined,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: isDark ? Colors.grey[700] : Colors.grey[100],
                          ),
                          style: TextStyle(
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Date of Birth Field
                        GestureDetector(
                          onTap: _isEditing ? _selectDate : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: isDark ? Colors.grey[600]! : Colors.grey[300]!,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              color: isDark ? Colors.grey[700] : Colors.grey[50],
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _dob != null
                                        ? '${_dob!.day}/${_dob!.month}/${_dob!.year}'
                                        : 'Chọn ngày sinh',
                                    style: TextStyle(
                                      color: _dob != null
                                          ? (isDark ? Colors.white : Colors.black87)
                                          : (isDark ? Colors.grey[400] : Colors.grey[600]),
                                    ),
                                  ),
                                ),
                                if (_isEditing)
                                  Icon(
                                    Icons.arrow_drop_down,
                                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Action Buttons
                  if (_isEditing) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _isEditing = false),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Hủy'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Lưu thay đổi',
                                    style: TextStyle(color: Colors.white),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  
                  const SizedBox(height: 32),
                  
                  // Logout Button
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.red[900] : Colors.red[50],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.red[700]! : Colors.red[200]!,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.logout,
                          color: isDark ? Colors.red[300] : Colors.red[600],
                          size: 24,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Đăng xuất',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.red[300] : Colors.red[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Đăng xuất khỏi tài khoản hiện tại',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.red[400] : Colors.red[500],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _isLoading ? null : _logout,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: isDark ? Colors.red[300]! : Colors.red[600]!,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isLoading
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: isDark ? Colors.red[300] : Colors.red[600],
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    'Đăng xuất',
                                    style: TextStyle(
                                      color: isDark ? Colors.red[300] : Colors.red[600],
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Future<void> _logout() async {
    print('Bắt đầu logout...');
    setState(() => _isLoading = true);
    
    try {
      // Thực hiện logout
      await AppwriteService.instance.logout();
      
      // Hiển thị thông báo thành công trước khi chuyển hướng
      Get.snackbar(
        'Thành công', 
        'Đã đăng xuất thành công',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 1),
      );
      
      // Delay một chút để snackbar hiển thị
      await Future.delayed(const Duration(milliseconds: 500));
      
    } catch (e) {
      print('Lỗi logout: $e');
      Get.snackbar(
        'Thông báo', 
        'Đã đăng xuất (có thể có lỗi nhỏ)',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 1),
      );
      await Future.delayed(const Duration(milliseconds: 500));
    }
    
    // Luôn chuyển về màn hình đăng nhập
    print('Chuyển về màn hình đăng nhập...');
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
      print('Đã chuyển về màn hình đăng nhập');
    } else {
      print('Widget không còn mounted');
    }
  }
}