import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _captchaCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;
  String? _captchaQuestion;
  String? _captchaSignature;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(duration: const Duration(milliseconds: 600), vsync: this);
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
    _loadCaptcha();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _captchaCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCaptcha() async {
    try {
      final res = await ApiService.getCaptcha();
      final data = res['data'] as Map;
      if (mounted) {
        setState(() {
          _captchaQuestion = data['question'];
          _captchaSignature = data['signature'];
        });
      }
    } catch (e) {
      // silently fail
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_captchaQuestion == null || _captchaSignature == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('验证码加载失败')),
        );
      }
      return;
    }
    if (_captchaCtrl.text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请输入验证码')),
        );
      }
      return;
    }
    setState(() => _loading = true);
    try {
      if (_isLogin) {
        final res = await ApiService.login(
          _usernameCtrl.text,
          _passwordCtrl.text,
          _captchaQuestion!,
          _captchaCtrl.text,
          _captchaSignature!,
        );
        final data = res['data'] as Map;
        if (mounted) {
          await context.read<AuthService>().login(
            data['token'],
            data['role'],
            data['username'],
            data['id'],
            tenantName: data['tenant_name'],
            tenantId: data['tenant_id'],
          );
        }
      } else {
        await ApiService.register(
          _usernameCtrl.text,
          _passwordCtrl.text,
          _captchaQuestion!,
          _captchaCtrl.text,
          _captchaSignature!,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('注册成功，请登录')),
          );
          setState(() => _isLogin = true);
          _passwordCtrl.clear();
          _captchaCtrl.clear();
          await _loadCaptcha();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
        _captchaCtrl.clear();
        await _loadCaptcha();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F4),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              children: [
                const SizedBox(height: 60),
                // App icon
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF006838), Color(0xFF4CAF50)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.view_in_ar, size: 36, color: Colors.white),
                ),
                const SizedBox(height: 24),
                // Title
                Text(
                  'Storekeeper',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[900],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '仓库物品管理系统',
                  style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                ),
                const SizedBox(height: 40),
                // Form
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('用户名', style: TextStyle(fontSize: 14, color: Colors.grey[700], fontWeight: FontWeight.w500)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _usernameCtrl,
                        decoration: InputDecoration(
                          hintText: '请输入用户名',
                          prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF006838)),
                          prefixIconConstraints: const BoxConstraints(minWidth: 48),
                        ),
                        validator: (v) => v == null || v.isEmpty ? '请输入用户名' : null,
                      ),
                      const SizedBox(height: 20),
                      Text('密码', style: TextStyle(fontSize: 14, color: Colors.grey[700], fontWeight: FontWeight.w500)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          hintText: '请输入密码',
                          prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF006838)),
                          prefixIconConstraints: const BoxConstraints(minWidth: 48),
                        ),
                        validator: (v) => v == null || v.isEmpty ? '请输入密码' : null,
                      ),
                      const SizedBox(height: 20),
                      // Captcha
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF0E8),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _captchaQuestion ?? '验证码加载中...',
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _captchaCtrl,
                                    decoration: const InputDecoration(
                                      hintText: '输入答案',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 48,
                              child: TextButton.icon(
                                onPressed: _loading ? null : _loadCaptcha,
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('刷新'),
                                style: TextButton.styleFrom(
                                  foregroundColor: primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                // Login button
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    elevation: 8,
                    shadowColor: primaryColor.withValues(alpha: 0.4),
                  ),
                  child: _loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_isLogin ? '登录' : '注册', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 16),
                // Switch
                TextButton(
                  onPressed: () => setState(() => _isLogin = !_isLogin),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 14),
                      children: [
                        TextSpan(text: _isLogin ? '没有账号？' : '已有账号？', style: TextStyle(color: Colors.grey[500])),
                        TextSpan(
                          text: _isLogin ? '去注册' : '去登录',
                          style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 60),
                // Footer
                Text(
                  '© 2026 Storekeeper · 让仓储更简单',
                  style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
