import 'package:flutter/material.dart';
import '../../domain/calculators/volume_calculator.dart';

class AppColors {
  AppColors._();

  // Core dark surfaces (Titanium Amber)
  static const Color titaniumBg = Color(0xFF0C0B0A);
  static const Color surfaceCard = Color(0xFF161412);
  static const Color surfaceElevated = Color(0xFF211E1B);
  static const Color borderSubtle = Color(0xFF332E29);

  // Typography tokens
  static const Color textPrimary = Color(0xFFF5F2EB);
  static const Color textSecondary = Color(0xFFA8A29E);
  static const Color textMuted = Color(0xFF78716C);

  // Brand accent
  static const Color amberAccent = Color(0xFFF59E0B);

  // Volume landmark zone colors
  static const Color zoneBelowMev = Color(0xFF78716C); // Warm Stone (< MEV)
  static const Color zoneMaintainingToMev = Color(
    0xFF60A5FA,
  ); // Steel Blue (MEV .. < MAV Low)
  static const Color zoneOptimalMav = Color(
    0xFF10B981,
  ); // Emerald (MAV Low .. MAV High)
  static const Color zoneApproachingMrv = Color(
    0xFFF59E0B,
  ); // Warm Amber (> MAV High .. MRV)
  static const Color zoneOverMrv = Color(0xFFEF4444); // Signal Red (> MRV)

  static Color forVolumeZone(VolumeZone zone) {
    return switch (zone) {
      VolumeZone.belowMev => zoneBelowMev,
      VolumeZone.maintainingToMev => zoneMaintainingToMev,
      VolumeZone.optimalMav => zoneOptimalMav,
      VolumeZone.approachingMrv => zoneApproachingMrv,
      VolumeZone.overMrv => zoneOverMrv,
    };
  }
}
