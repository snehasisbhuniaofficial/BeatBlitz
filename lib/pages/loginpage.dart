import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;
import 'package:music_streaming_app/models/user.dart';
import 'package:music_streaming_app/pages/dashboard.dart';
import 'package:music_streaming_app/pages/signuppage.dart';
import 'package:music_streaming_app/pages/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:email_otp_auth/email_otp_auth.dart';
import 'package:pinput/pinput.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> loginUser({
    required BuildContext context,
    required String email,
    required String password,
  }) async {
    final supabase = Supabase.instance.client;

    setState(() => _isLoading = true);

    try {
      final userRecord = await supabase
          .from('Users')
          .select()
          .eq('email', email)
          .maybeSingle();

      if (userRecord == null) {
        Fluttertoast.showToast(
          msg: "Email not registered.",
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
        setState(() => _isLoading = false);
        return;
      }

      final storedHashedPassword = userRecord['password'];
      final isPasswordValid = BCrypt.checkpw(password, storedHashedPassword);

      if (!isPasswordValid) {
        Fluttertoast.showToast(
          msg: "Incorrect password",
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
        setState(() => _isLoading = false);
        return;
      }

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
        msg: "Login successful!",
        backgroundColor: Colors.green,
        textColor: Colors.white,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DashboardPage(user, globalclass.controller.stream),
        ),
      );
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Unexpected error: $e",
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showForgotPasswordDialog(BuildContext context) async {
    final emailController = TextEditingController();
    final otpController = TextEditingController();
    final newPasswordController = TextEditingController();

    int step = 0;
    bool isLoading = false;
    bool showPassword = false;
    int resendSeconds = 30;
    Timer? otpTimer;

    final supabase = Supabase.instance.client;

    void startResendTimer(StateSetter setState) {
      resendSeconds = 30;
      otpTimer?.cancel();
      otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (resendSeconds == 0) {
          timer.cancel();
        } else {
          setState(() => resendSeconds--);
        }
      });
    }

    Future<void> sendOtp(StateSetter setState, String email) async {
      setState(() => isLoading = true);
      try {
        final userExists = await supabase
            .from('Users')
            .select('id')
            .eq('email', email)
            .maybeSingle();

        if (userExists == null) {
          Fluttertoast.showToast(
            msg: "Email not registered.",
            backgroundColor: Colors.red,
          );
          setState(() => isLoading = false);
          return;
        }

        var res = await EmailOtpAuth.sendOTP(email: emailController.text);
        if (res["message"] == "Email Send") {
          Fluttertoast.showToast(
            msg: "OTP sent to your email ✅",
            backgroundColor: Colors.green,
          );
          step = 1;
          otpController.clear();
          startResendTimer(setState);
          setState(() {});
        } else {
          Fluttertoast.showToast(
            msg: "Failed to send OTP ❌",
            backgroundColor: Colors.red,
          );
        }
      } catch (e) {
        Fluttertoast.showToast(
          msg: "Error sending OTP: $e",
          backgroundColor: Colors.red,
        );
      } finally {
        setState(() => isLoading = false);
      }
    }

    Future<void> verifyOtp(StateSetter setState, String userOtp) async {
      setState(() => isLoading = true);
      try {
        var res = await EmailOtpAuth.verifyOtp(otp: otpController.text);
        if (res["message"] == "OTP Verified") {
          Fluttertoast.showToast(
            msg: "OTP Verified",
            backgroundColor: Colors.green,
          );
          step = 2;
          newPasswordController.clear();
          setState(() {});
        }
        else if(res["data"] == "Invalid OTP"){
          Fluttertoast.showToast(
            msg: "Invalid OTP ",
            backgroundColor: Colors.red,
          );
        }
         else if(res["data"] == "OTP Expired"){
           Fluttertoast.showToast(
            msg: "OTP Expired ",
            backgroundColor: Colors.red,
          );
        }
      } catch (e) {
        Fluttertoast.showToast(
          msg: "Error verifying OTP: $e",
          backgroundColor: Colors.red,
        );
      } finally {
        setState(() => isLoading = false);
      }
    }

    Future<void> resetPassword(StateSetter setState) async {
      setState(() => isLoading = true);
      final email = emailController.text.trim();
      final newPassword = newPasswordController.text.trim();
      if (newPassword.length < 8) {
        Fluttertoast.showToast(
          msg: "Password must be at least 8 characters",
          backgroundColor: Colors.red,
        );
        return;
      }
      try {
        final hashedPassword = BCrypt.hashpw(newPassword, BCrypt.gensalt());
        await supabase
            .from('Users')
            .update({'password': hashedPassword})
            .eq('email', email);

        Fluttertoast.showToast(
          msg: "Password updated successfully",
          backgroundColor: Colors.green,
        );
        Navigator.pop(context);
      } catch (e) {
        Fluttertoast.showToast(
          msg: "Error updating password: $e",
          backgroundColor: Colors.red,
        );
      } finally {
        setState(() => isLoading = false);
      }
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setState) {
            final defaultPinTheme = PinTheme(
              width: 50,
              height: 50,
              textStyle: const TextStyle(fontSize: 20, color: Colors.white),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2C),
                borderRadius: BorderRadius.circular(12),
              ),
            );
            final focusedPinTheme = defaultPinTheme.copyWith(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF1DB954), width: 2),
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFF2C2C2C),
              ),
            );
            return PopScope(
              canPop: false,
              child: Stack(
                children: [
                  AlertDialog(
                    backgroundColor: const Color(0xFF181818),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    title: const Text(
                      "Forgot Password",
                      style: TextStyle(color: Colors.white),
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (step == 0) ...[
                          TextField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: "Enter your registered email",
                              hintStyle: const TextStyle(color: Colors.grey),
                              prefixIcon: const Icon(
                                Icons.email,
                                color: Colors.grey,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.green,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (step == 1) ...[
                          const Text(
                            "Enter OTP sent to your email",
                            style: TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 10),
                          Pinput(
                            length: 6,
                            controller: otpController,
                            defaultPinTheme: defaultPinTheme,
                            focusedPinTheme: focusedPinTheme,
                            onCompleted: (value) {
                              verifyOtp(setState, value.trim());
                            },
                          ),
                          const SizedBox(height: 8),
                          if (resendSeconds > 0)
                            Text(
                              "You can resend OTP in $resendSeconds seconds",
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        step = 0;
                                        setState(() {});
                                      },
                                child: const Text(
                                  "Change Email",
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  if (isLoading) return;
                                  if (resendSeconds > 0) {
                                    Fluttertoast.showToast(
                                      msg:
                                          "Please wait $resendSeconds seconds before resending OTP",
                                      backgroundColor: Colors.red,
                                    );
                                  } else {
                                    sendOtp(
                                      setState,
                                      emailController.text.trim(),
                                    );
                                    startResendTimer(setState);
                                  }
                                },
                                style: ButtonStyle(
                                  foregroundColor: WidgetStateColor.resolveWith(
                                    (states) {
                                      return resendSeconds > 0
                                          ? Colors.grey
                                          : Colors.white70;
                                    },
                                  ),
                                ),
                                child: Text(
                                  resendSeconds > 0
                                      ? "Resend OTP ($resendSeconds s)"
                                      : "Resend OTP",
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (step == 2) ...[
                          TextField(
                            controller: newPasswordController,
                            obscureText: !showPassword,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: "Enter new password",
                              hintStyle: const TextStyle(color: Colors.grey),
                              prefixIcon: const Icon(
                                Icons.lock,
                                color: Colors.grey,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  showPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: Colors.grey,
                                ),
                                onPressed: () {
                                  setState(() => showPassword = !showPassword);
                                },
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.green,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "Password must be at least 8 characters",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    actions: [
                      if (!isLoading)
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            "Cancel",
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      if (!isLoading)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1DB954),
                          ),
                          onPressed: () {
                            if (step == 0) {
                              final email = emailController.text.trim();
                              if (email.isEmpty) {
                                Fluttertoast.showToast(
                                  msg: "Enter an email",
                                  backgroundColor: Colors.red,
                                );
                                return;
                              }
                              sendOtp(setState, email);
                            } else if (step == 1) {
                              final otp = otpController.text.trim();
                              if (otp.length != 6) {
                                Fluttertoast.showToast(
                                  msg: "Enter 6-digit OTP",
                                  backgroundColor: Colors.red,
                                );
                                return;
                              }
                              verifyOtp(setState, otp);
                            } else if (step == 2) {
                              resetPassword(setState);
                            }
                          },
                          child: Text(
                            step == 0
                                ? "Send OTP"
                                : step == 1
                                ? "Verify OTP"
                                : "Reset Password",
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  if (isLoading)
                    Positioned.fill(
                      child: AbsorbPointer(
                        absorbing: true,
                        child: Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.green,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    ).then((_) {
      otpTimer?.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;

    // breakpoints
    final bool isTablet = screenWidth >= 600 && screenWidth < 1024;
    final bool isDesktop = screenWidth >= 1024;

    double baseFont = isTablet
        ? 18
        : isDesktop
        ? 20
        : 14;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: screenWidth * 0.08,
                vertical: screenHeight * 0.02,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Form(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  key: _formKey,
                  child: Column(
                    children: [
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
                          radius: isTablet ? 32 : 28,
                          backgroundColor: Colors.black,
                          child: ClipOval(
                            child: Image.asset(
                              "assets/images/playstore.png",
                              fit: BoxFit.cover,
                              width: isTablet ? 40 : 34,
                              height: isTablet ? 40 : 34,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.03),
                      Text(
                        'Hello, Welcome back to your account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: baseFont,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.03),

                      // Email
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        controller: _emailController,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Email Required";
                          } else if (!RegExp(
                            r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                          ).hasMatch(value)) {
                            return "Please enter valid email";
                          }
                          return null;
                        },
                        decoration: _spotifyInputDecoration(
                          hint: 'Enter Your Email',
                          icon: Icons.email,
                          label: 'Email',
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.02),

                      // Password
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        controller: _passwordController,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        obscureText: _obscurePassword,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Password Required";
                          } else if (value.length < 8) {
                            return 'Password must be at least 8 characters';
                          }
                          return null;
                        },
                        decoration: _spotifyInputDecoration(
                          hint: 'Enter Your Password',
                          icon: Icons.lock,
                          label: 'Password',
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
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
                      SizedBox(height: screenHeight * 0.01),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            _showForgotPasswordDialog(context);
                          },
                          child: Text(
                            'Forgot password?',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: baseFont * 0.9,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.02),

                      // Login button
                      ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                if (_formKey.currentState!.validate()) {
                                  final email = _emailController.text.trim();
                                  final password = _passwordController.text
                                      .trim();

                                  loginUser(
                                    context: context,
                                    email: email,
                                    password: password,
                                  );
                                }
                              },
                        style: _spotifyButtonStyle(),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                'Login',
                                style: TextStyle(fontSize: baseFont),
                              ),
                      ),
                      SizedBox(height: screenHeight * 0.025),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account?",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: baseFont * 0.9,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SignupPage(),
                                ),
                              );
                            },
                            child: Text(
                              'Sign up',
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: baseFont,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _spotifyInputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
    String? label,
  }) {
    return InputDecoration(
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
