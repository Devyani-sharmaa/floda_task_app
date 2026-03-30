/// main.dart
/// ─────────────────────────────────────────────────────────────────────────────
/// This is where the Flutter app starts.
/// Every Flutter app must have a main() function and a root widget.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/task_provider.dart';
import 'screens/task_list_screen.dart';

void main() {
  // Run the app — this is the Flutter entry point
  runApp(const FlodoApp());
}

class FlodoApp extends StatelessWidget {
  const FlodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      // Register all providers here so any screen can access them
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
      ],
      child: MaterialApp(
        title: 'Flodo Task Manager',
        debugShowCheckedModeBanner: false, // Hides the red "Debug" banner
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF7B61FF),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
          // Override default font rendering
          textTheme: const TextTheme(
            bodyMedium: TextStyle(fontFamily: 'sans-serif'),
          ),
        ),
        home: const TaskListScreen(), // First screen shown to the user
      ),
    );
  }
}
