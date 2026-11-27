import 'package:vibration/vibration.dart';

class VibrationService {
  VibrationService._();
  static final VibrationService instance = VibrationService._();

  /// Vibre avec un motif standard si l'appareil dispose d'un vibreur
  Future<void> vibrer({int durationMs = 500}) async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        await Vibration.vibrate(duration: durationMs);
      }
    } catch (_) {
      // Les appareils sans vibreur ou erreurs sont ignorés silencieusement
    }
  }

  /// Motif de vibration court pour notification
  Future<void> vibrerNotification() async {
    try {
      final hasCustom = await Vibration.hasCustomVibrationsSupport();
      if (hasCustom == true) {
        await Vibration.vibrate(pattern: [0, 250, 150, 250]);
      } else {
        await vibrer(durationMs: 400);
      }
    } catch (_) {
      // Ignoré silencieusement
    }
  }
}
