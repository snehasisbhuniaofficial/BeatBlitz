import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_streaming_app/main.dart';
import 'package:music_streaming_app/models/user.dart';
import 'package:music_streaming_app/pages/dashboard.dart';
import 'package:music_streaming_app/pages/loginpage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen> {
  static const String KEYLOGIN = "login";

  @override
  void initState() {
    super.initState();
    if (globalclass.isPlayer == false) {
      player = AudioPlayer();
      globalclass.isPlayer = true;
    }

    Timer(const Duration(seconds: 3), whereToGo);
  }

  void whereToGo() async {
    var sharedPref = await SharedPreferences.getInstance();
    var isLoggedIn = sharedPref.getBool(KEYLOGIN);

    String id = sharedPref.getString("id") ?? "";
    String name = sharedPref.getString("name") ?? "";
    String phone = sharedPref.getString("phone") ?? "";
    String email = sharedPref.getString("email") ?? "";
    String photo = sharedPref.getString("photo") ?? "";
    if (isLoggedIn != null) {
      if (isLoggedIn) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardPage(
              Users(id, name, phone, email, photo),
              globalclass.controller.stream,
            ),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
      }
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    final logoSize = screenWidth * 0.20;
    final borderWidth = screenWidth * 0.010;
    final titleFontSize = screenWidth * 0.07;
    final creditFontSize = screenWidth * 0.032;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 1000),
                  tween: Tween(begin: 0.0, end: 1.0),
                  curve: Curves.easeIn,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: logoSize,
                        height: logoSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF1DB954),
                            width: borderWidth,
                          ),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            "assets/images/playstore.png",
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.03),
                      Text(
                        "BeatBlitz",
                        style: TextStyle(
                          fontSize: titleFontSize,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: screenHeight * 0.025),
              child: Text(
                "Developed by Snehasis Bhunia",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: creditFontSize,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
