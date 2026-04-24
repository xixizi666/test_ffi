import 'package:flutter/material.dart';

import 'ffi_demo_page.dart';
import 'utils/leak_detector.dart';

void main() {
  // 只在 debug 模式启用泄漏检测
  LeakDetector.enableInDebug();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter FFI Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const FfiDemoPage(),
    );
  }
}
