import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart';
import 'package:get/get.dart';
import '../helper/appwrite_service.dart';
import '../helper/pref.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isRegister = false;
  bool _isLoading = false;
  String? _errorMessage;
  bool _obscurePassword = true;

  /// Đăng nhập
  void _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = "Vui lòng nhập tài khoản, mật khẩu.";
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await AppwriteService.instance.login(
        email: email,
        password: password,
      );
      try {
        final user = await AppwriteService.instance.account.get();
        Pref.userName = user.name;
        Pref.userEmail = user.email;
      } catch (_) {}
      // Không chặn bởi trạng thái xác minh để tránh lỗi URL redirect
      setState(() => _isLoading = false);
      Get.offAllNamed('/home');
    } on AppwriteException catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Lỗi (${e.code}): ${e.message}';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Lỗi không xác định: $e";
      });
    }
  }

  /// Đăng ký
  void _register() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await AppwriteService.instance.register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
      );
      // Tạo session và vào thẳng app
      await AppwriteService.instance.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      try {
        final user = await AppwriteService.instance.account.get();
        Pref.userName = user.name;
        Pref.userEmail = user.email;
      } catch (_) {}
      setState(() => _isLoading = false);
      Get.offAllNamed('/home');
    } on AppwriteException catch (e) {
      if (e.code == 409) {
        // Email đã tồn tại → thử đăng nhập luôn với mật khẩu vừa nhập
        try {
          await AppwriteService.instance.login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
          setState(() => _isLoading = false);
          Get.offAllNamed('/home');
          return;
        } on AppwriteException catch (loginErr) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Email đã đăng ký. ${loginErr.message ?? 'Vui lòng đăng nhập.'}';
          });
          return;
        }
      }
      setState(() {
        _isLoading = false;
        _errorMessage = "Lỗi: ${e.message}";
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Lỗi không xác định: $e";
      });
    }
  }

  // ...existing code...

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tab chọn Login / Signup
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isRegister = false;
                            _errorMessage = null;
                          });
                        },
                        child: Column(
                          children: [
                            Text(
                              'Log in',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: !_isRegister ? Colors.black : Colors.grey[400],
                              ),
                            ),
                            Container(
                              height: 2,
                              color: !_isRegister ? Colors.black : Colors.transparent,
                              margin: const EdgeInsets.only(top: 4),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isRegister = true;
                            _errorMessage = null;
                          });
                        },
                        child: Column(
                          children: [
                            Text(
                              'Sign up',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 22,
                                color: _isRegister ? Colors.black : Colors.grey[400],
                              ),
                            ),
                            Container(
                              height: 2,
                              color: _isRegister ? Colors.black : Colors.transparent,
                              margin: const EdgeInsets.only(top: 4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                if (_isRegister)
                  TextField(
                    controller: _nameController,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      labelText: 'Your Name',
                      labelStyle: TextStyle(color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                  ),
                if (_isRegister) const SizedBox(height: 16),
                TextField(
                  controller: _emailController,
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    labelText: 'Your Email',
                    labelStyle: TextStyle(color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  style: const TextStyle(color: Colors.black),
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    labelStyle: TextStyle(color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                        color: Colors.grey,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed('/forgot-password-flow');
                    },
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(color: Color(0xFF3B5BFE)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (_errorMessage != null)
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B5BFE),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: _isLoading ? null : (_isRegister ? _register : _login),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Continue',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey[300], thickness: 1)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('Or', style: TextStyle(color: Colors.grey)),
                    ),
                    Expanded(child: Divider(color: Colors.grey[300], thickness: 1)),
                  ],
                ),
                const SizedBox(height: 16),
                // ...existing code...
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isRegister
                          ? "Already have an account? "
                          : "Don't have an account? ",
                      style: const TextStyle(color: Colors.grey),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isRegister = !_isRegister;
                          _errorMessage = null;
                        });
                      },
                      child: Text(
                        _isRegister ? 'Log in' : 'Sign up',
                        style: const TextStyle(color: Color(0xFF3B5BFE), fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
