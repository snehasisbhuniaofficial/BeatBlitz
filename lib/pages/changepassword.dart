import 'dart:async';
import 'package:email_otp_auth/email_otp_auth.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pinput/pinput.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bcrypt/bcrypt.dart';

class ChangePasswordPage extends StatefulWidget {
  final String email;
  const ChangePasswordPage({super.key, required this.email});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final TextEditingController currentController = TextEditingController();
  final TextEditingController newController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();

  bool _isUpdatingPassword = false;

  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;

  Future<void> _updatePassword() async {
    final current = currentController.text.trim();
    final newPass = newController.text.trim();
    final confirm = confirmController.text.trim();

    if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      Fluttertoast.showToast(msg: "Please fill all fields");
      return;
    }

    if (newPass != confirm) {
      Fluttertoast.showToast(msg: "New passwords do not match");
      return;
    }

    if (newPass.length < 8) {
      Fluttertoast.showToast(msg: "New password must be at least 8 characters");
      return;
    }

    setState(() => _isUpdatingPassword = true);

    try {
      final client = Supabase.instance.client;

      final res = await client
          .from('Users')
          .select('password')
          .eq('email', widget.email)
          .maybeSingle();

      if (res == null || res['password'] == null) {
        Fluttertoast.showToast(msg: "User not found");
        return;
      }

      final storedHash = res['password'] as String;

      if (!BCrypt.checkpw(current, storedHash)) {
        Fluttertoast.showToast(msg: "Current password is incorrect");
        return;
      }

      final newHash = BCrypt.hashpw(newPass, BCrypt.gensalt());

      await client
          .from('Users')
          .update({'password': newHash})
          .eq('email', widget.email);

      Fluttertoast.showToast(msg: "Password changed successfully!");
      Navigator.pop(context);
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e");
    } finally {
      if (mounted) setState(() => _isUpdatingPassword = false);
    }
  }

  Future<void> _showForgotPasswordDialog(BuildContext context) async {
    final emailController = TextEditingController(
      text: widget.email.toString().trim(),
    );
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
        } else if (res["data"] == "Invalid OTP") {
          Fluttertoast.showToast(
            msg: "Invalid OTP ",
            backgroundColor: Colors.red,
          );
        } else if (res["data"] == "OTP Expired") {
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
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: const Text(
          "Change Password",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF1E1E1E),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildPasswordField(
                "Current Password",
                currentController,
                show: _showCurrent,
                onToggle: () => setState(() => _showCurrent = !_showCurrent),
              ),
              const SizedBox(height: 16),
              _buildPasswordField(
                "New Password",
                newController,
                show: _showNew,
                onToggle: () => setState(() => _showNew = !_showNew),
              ),
              const SizedBox(height: 16),
              _buildPasswordField(
                "Confirm New Password",
                confirmController,
                show: _showConfirm,
                onToggle: () => setState(() => _showConfirm = !_showConfirm),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      _showForgotPasswordDialog(context);
                    },
                    child: Text(
                      "Forgot Password ?",
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isUpdatingPassword ? null : _updatePassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isUpdatingPassword
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Change Password",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField(
    String label,
    TextEditingController controller, {
    required bool show,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: !show,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF1E1E1E),
        hintText: label,
        hintStyle: const TextStyle(color: Colors.grey),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            show ? Icons.visibility : Icons.visibility_off,
            color: Colors.grey,
          ),
          onPressed: onToggle,
        ),
      ),
    );
  }
}
