import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const GalleryApp());
}

class GalleryApp extends StatelessWidget {
  const GalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Animation',
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}
