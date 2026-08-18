import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:guru/splash/splash.dart';

class ForceIPv4HttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.connectionTimeout = const Duration(seconds: 15);
    client.idleTimeout = const Duration(seconds: 15);
    return client;
  }

  Future<List<InternetAddress>> lookup(
    String host, {
    InternetAddressType? type,
  }) {
    return InternetAddress.lookup(host, type: InternetAddressType.IPv4);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  HttpOverrides.global = ForceIPv4HttpOverrides();

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return MaterialApp(
          title: 'GURUJI APP',
          theme: ThemeData(
            primarySwatch: Colors.deepOrange,
            scaffoldBackgroundColor: Colors.black,

            // ✅ WHITE loader with GREY background track
            progressIndicatorTheme: const ProgressIndicatorThemeData(
              color: Colors.white, // White animated part
              circularTrackColor: Color(0xFF424242), // Light grey track
            ),
            dialogTheme: DialogThemeData(backgroundColor: Colors.white),
          ),
          debugShowCheckedModeBanner: false,
          home: const SplashScreen(),
        );
      },
    );
  }
}
