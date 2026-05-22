import 'package:flutter/material.dart';
import 'package:youscribe_sdk_example/src/app/demo_app.dart';
import 'package:youscribe_sdk_example/src/app/demo_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final controller = DemoController();
  await controller.initialize();

  runApp(DemoApp(controller: controller));
}
