// lib/main.dart
import 'dart:async'; // Importante para el manejo de errores
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';
import 'screens/home_screen.dart';

void main() {
  // Usaremos runZonedGuarded para atrapar cualquier error que ocurra durante el inicio.
  runZonedGuarded<Future<void>>(() async {
    // Si todo va bien, se ejecuta la app normal.
    runApp(const MyApp());
  }, (error, stack) {
    // Si ocurre un error, en lugar de una pantalla en blanco, ejecutamos la app de error.
    runApp(ErrorApp(error: error.toString()));
  });
}

// --- La aplicación principal (sin cambios) ---
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => BluetoothService(),
      child: MaterialApp(
        title: 'IoT Control Panel',
        theme: ThemeData(
          primarySwatch: Colors.indigo,
          useMaterial3: true,
          brightness: Brightness.dark,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}

// --- NUEVO: Una aplicación de emergencia para mostrar errores ---
class ErrorApp extends StatelessWidget {
  final String error;

  const ErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Application Error'),
          backgroundColor: Colors.red,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 60),
                const SizedBox(height: 20),
                const Text(
                  'An error occurred while starting the app:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  error, // Aquí se muestra el mensaje de error real
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}