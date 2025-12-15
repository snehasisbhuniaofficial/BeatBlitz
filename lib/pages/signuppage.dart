import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;
import 'package:music_streaming_app/models/user.dart';
import 'package:music_streaming_app/pages/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:music_streaming_app/pages/dashboard.dart';
import 'package:music_streaming_app/pages/loginpage.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmpassword = TextEditingController();

  bool _obscurePassword = true;
  bool type = true;
  bool isLoading = false;

  Future<void> signUpUser() async {
    final supabase = Supabase.instance.client;
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    try {
      final emailCheck = await supabase
          .from('Users')
          .select()
          .eq('email', email)
          .maybeSingle();

      if (emailCheck != null) {
        Fluttertoast.showToast(
          msg: "Email already exists",
          backgroundColor: Colors.red,
        );
        return;
      }

      final phoneCheck = await supabase
          .from('Users')
          .select()
          .eq('phone', phone)
          .maybeSingle();

      if (phoneCheck != null) {
        Fluttertoast.showToast(
          msg: "Phone number already exists",
          backgroundColor: Colors.red,
        );
        return;
      }

      final hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

      final userRecord = await supabase
          .from('Users')
          .insert({
            'name': name,
            'phone': phone,
            'email': email,
            'password': hashedPassword,
            'photo':
                "https://vjqrhwqrnzypbmnmwjbi.supabase.co/storage/v1/object/public/user/default_image.png",
          })
          .select()
          .single();

      var sharedPref = await SharedPreferences.getInstance();
      sharedPref.setBool(SplashScreenState.KEYLOGIN, true);

      sharedPref.setString("id", userRecord['id'].toString());
      sharedPref.setString("name", userRecord['name'].toString());
      sharedPref.setString("phone", userRecord['phone'].toString());
      sharedPref.setString("email", userRecord['email'].toString());
      sharedPref.setString("photo", userRecord['photo'].toString());

      Users user = Users(
        userRecord['id'].toString(),
        userRecord['name'].toString(),
        userRecord['phone'].toString(),
        userRecord['email'].toString(),
        userRecord['photo'].toString(),
      );

      Fluttertoast.showToast(
        msg: "Account created successfully!",
        backgroundColor: Colors.green,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DashboardPage(user, globalclass.controller.stream),
        ),
      );
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e", backgroundColor: Colors.red);
      print("SignUp Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth > 600 && constraints.maxWidth < 1024;
            final isDesktop = constraints.maxWidth >= 1024;

            // Adjust sizes based on device
            final avatarRadius = isDesktop ? 55 : (isTablet ? 45 : 36);
            final avatarImageSize = isDesktop ? 90 : (isTablet ? 70 : 58);
            final titleFontSize = isDesktop ? 20 : (isTablet ? 18 : 16);

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isDesktop ? 500 : (isTablet ? 400 : screenWidth * 0.9),
                  ),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo with border
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF1DB954),
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: avatarRadius.toDouble(),
                            backgroundColor: Colors.black,
                            child: ClipOval(
                              child: Image.asset(
                                "assets/images/playstore.png",
                                fit: BoxFit.cover,
                                width: avatarImageSize.toDouble(),
                                height: avatarImageSize.toDouble(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Join us on an exciting journey by creating your account',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: titleFontSize.toDouble(), color: Colors.white),
                        ),
                        const SizedBox(height: 24),

                        // Name
                        _buildTextField(
                          controller: _nameController,
                          hint: 'Enter Your Name',
                          label: 'Name',
                          icon: Icons.person,
                          validator: (value) =>
                              value!.isEmpty ? "Name Required" : null,
                        ),
                        const SizedBox(height: 12),

                        // Phone
                        _buildTextField(
                          controller: _phoneController,
                          hint: 'Enter Your Phone Number',
                          label: 'Phone Number',
                          icon: Icons.phone_android_rounded,
                          keyboardType: TextInputType.phone,
                          validator: (value) {
                            if (value!.isEmpty) return "Phone no Required";
                            if (value.length < 10) {
                              return "Please enter valid phone";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Email
                        _buildTextField(
                          controller: _emailController,
                          hint: 'Enter Email ID',
                          label: 'Email',
                          icon: Icons.email,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value!.isEmpty) return "Email Required";
                            if (!RegExp(
                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                            ).hasMatch(value)) {
                              return "Please enter valid email";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Password
                        _buildTextField(
                          controller: _passwordController,
                          hint: 'Enter Your Password',
                          label: 'Password',
                          icon: Icons.lock,
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                          validator: (value) {
                            if (value!.isEmpty) return "Password Required";
                            if (value.length < 8) return 'Minimum 8 characters';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Confirm Password
                        _buildTextField(
                          controller: _confirmpassword,
                          hint: 'Confirm your password',
                          label: 'Confirm Password',
                          icon: Icons.lock,
                          obscureText: type,
                          suffixIcon: IconButton(
                            icon: Icon(
                              type ? Icons.visibility_off : Icons.visibility,
                              color: Colors.grey,
                            ),
                            onPressed: () => setState(() => type = !type),
                          ),
                          validator: (value) {
                            if (value!.isEmpty) {
                              return "Please re-enter your Password";
                            }
                            if (_passwordController.text !=
                                _confirmpassword.text) {
                              return "Passwords do not match";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Signup button
                        ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  if (_formKey.currentState!.validate()) {
                                    setState(() => isLoading = true);
                                    await signUpUser();
                                    setState(() => isLoading = false);
                                  } else {
                                    Fluttertoast.showToast(
                                      msg: "Please fill in all required fields",
                                      backgroundColor: Colors.red,
                                    );
                                  }
                                },
                          style: _spotifyButtonStyle(),
                          child: isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text("Sign Up"),
                        ),
                        const SizedBox(height: 20),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Already have an account?',
                                style: TextStyle(color: Colors.white)),
                            TextButton(
                              onPressed: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginPage(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Login',
                                style: TextStyle(color: Colors.green),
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
          },
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white),
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFB3B3B3)),
        prefixIcon: Icon(icon, color: const Color(0xFFB3B3B3)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFF181818),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: Color(0xFF2C2C2C), width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: Color(0xFF2C2C2C), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: Color(0xFF1DB954), width: 1.5),
        ),
      ),
    );
  }

  ButtonStyle _spotifyButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF1DB954),
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    );
  }
}
