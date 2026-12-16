import 'package:material_ui/material_ui.dart';

import 'src/iframe_tester_page.dart';

void main() => runApp(const MobileIframeTesterApp());

class MobileIframeTesterApp extends StatelessWidget {
  const MobileIframeTesterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mobile Iframe Tester',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF020217),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B5FD6),
          brightness: Brightness.dark,
        ),
      ),
      home: const IframeTesterPage(),
    );
  }
}
