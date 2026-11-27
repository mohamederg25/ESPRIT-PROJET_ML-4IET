import 'package:shared_preferences/shared_preferences.dart';

class ReglagesEmploiRepository {
  static const String keyNotificationsActives = 'emploi_notifications_actives';
  static const String keyVibrationActive = 'emploi_vibration_active';
  static const String keyRappelDefautMinutes = 'emploi_rappel_defaut_minutes';
  static const String keyVueParDefaut = 'emploi_vue_par_defaut';

  Future<bool> getNotificationsActives() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyNotificationsActives) ?? true;
  }

  Future<void> setNotificationsActives(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyNotificationsActives, value);
  }

  Future<bool> getVibrationActive() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyVibrationActive) ?? true;
  }

  Future<void> setVibrationActive(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyVibrationActive, value);
  }

  Future<int> getRappelDefautMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(keyRappelDefautMinutes) ?? 15;
  }

  Future<void> setRappelDefautMinutes(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(keyRappelDefautMinutes, value);
  }

  Future<String> getVueParDefaut() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyVueParDefaut) ?? 'JOUR'; // JOUR ou SEMAINE
  }

  Future<void> setVueParDefaut(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyVueParDefaut, value);
  }
}
