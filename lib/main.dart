import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:music_streaming_app/pages/splash_screen.dart';

const supabaseUrl = 'https://vjqrhwqrnzypbmnmwjbi.supabase.co';
const supabaseKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZqcXJod3Fybnp5cGJtbm13amJpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTMxOTY1MDQsImV4cCI6MjA2ODc3MjUwNH0._NfeRnimRlx35IKxAwaXc4WQMXQDABEXavH_Wr0dmy8';

late AudioPlayer player;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.ryanheise.bg_demo.channel.audio',
    androidNotificationChannelName: 'Audio playback',
    androidNotificationOngoing: true,
  );
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'BeatBlitz',
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}
