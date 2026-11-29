import 'package:flutter/material.dart';

import '../../features/dashboard/domain/entities/reading.dart';

class AppTheme {
  AppTheme._();

  static const brand = Color(0xFF0B5D3B);

  static ThemeData light() => ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: brand),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      );

  static ({Color color, IconData icon, String label}) status(HumidityStatus s) => switch (s) {
        HumidityStatus.normal => (color: const Color(0xFF1B7F3B), icon: Icons.check_circle, label: 'Normal'),
        HumidityStatus.attention => (color: const Color(0xFFB26A00), icon: Icons.warning_amber_rounded, label: 'Atenção'),
        HumidityStatus.critical => (color: const Color(0xFFC62828), icon: Icons.error, label: 'Crítico'),
      };
}
