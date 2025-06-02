import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:group_expense_management/screens/forgot_password_screen.dart';
import 'package:group_expense_management/screens/home_screen.dart';
import 'package:group_expense_management/screens/signup_screen.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/group_provider.dart';
import '../services/secure_storage_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool rememberMe = false;
  bool isLoading = false;
  bool isHidePassword = true;

  void login(BuildContext context) async {
    setState(() => isLoading = true);

    final rootContext = Navigator.of(context).context;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final success = await authProvider.login(
      emailController.text.trim(),
      passwordController.text.trim(),
    );

    setState(() => isLoading = false);
    if (success) {
      final groupProvider = Provider.of<GroupProvider>(context, listen: false);
      await groupProvider.initialize();
      ScaffoldMessenger.of(rootContext).showSnackBar(
        const SnackBar(content: Text('Login successful')),
      );
      if(rememberMe){
        await SecureStorageService.saveLoginCredentials(
          emailController.text.trim(),
          passwordController.text.trim(),
        );
        Navigator.push(rootContext, MaterialPageRoute(builder: (context) => HomeScreen()));
      } else {
        await SecureStorageService.clearLoginCredentials();
      }
    } else {
      ScaffoldMessenger.of(rootContext).showSnackBar(
        const SnackBar(content: Text('Invalid credentials')),
      );
    }
  }
  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  void _loadSavedCredentials() async {
    final creds = await SecureStorageService.getLoginCredentials();
    if (creds['email'] != null && creds['password'] != null) {
      setState(() {
        emailController.text = creds['email']!;
        passwordController.text = creds['password']!;
        rememberMe = true;
      });
    }
  }
  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFFFF8C42); // 🎨 Cam nổi bật
    final Color backgroundColor = const Color(0xFFFFF7F0); // nền pastel nhẹ
    final TextStyle titleStyle = TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.bold,
      color: Colors.grey[800],
    );

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              Text("Welcome Back 👋", style: titleStyle),
              const SizedBox(height: 8),
              Text(
                "Login to continue",
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: emailController,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passwordController,
                      obscureText: isHidePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            isHidePassword ? Icons.visibility_off : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              isHidePassword = !isHidePassword;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Checkbox(
                          value: rememberMe,
                          activeColor: primaryColor,
                          onChanged: (val) => setState(() => rememberMe = val!),
                        ),
                        const Text("Remember me"),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => ForgotPasswordScreen(),));
                          },
                          child: const Text("Forgot Password?"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : () => login(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text("Login", style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextButton(
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => SignUpScreen(),));
                      },
                      child: const Text("Don't have an account? Sign up"),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
