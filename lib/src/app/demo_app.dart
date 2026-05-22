import 'package:flutter/material.dart';
import 'package:youscribe_sdk_example/src/app/demo_controller.dart';
import 'package:youscribe_sdk_example/src/app/demo_page.dart';

class DemoApp extends StatelessWidget {
  const DemoApp({required this.controller, super.key});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF0C6E78);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'YouScribe SDK Example',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seedColor),
        scaffoldBackgroundColor: const Color(0xFFF4F6F3),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Colors.transparent,
          foregroundColor: Color(0xFF122023),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFD8E0DD)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: seedColor, width: 1.4),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: const BorderSide(color: Color(0xFFD8E0DD)),
          ),
        ),
      ),
      home: DemoPage(controller: controller),
    );
  }
}
