import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'constants/app_colors.dart';
import 'controllers/rappel_controller.dart';
import 'services/notification_service.dart';
import 'services/rappel_surveillance.dart';
import 'views/pages/emploi_du_temps_page.dart';
import 'views/pages/emploi_editeur_page.dart';
import 'views/pages/emploi_detail_page.dart';
import 'views/pages/reglages_rappels_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');

  // Initialisation du service commun de notifications
  await NotificationService.instance.initialize();

  // Reprogrammation des rappels actifs futurs au démarrage
  try {
    await RappelController().reprogrammerTousLesRappelsFuturs();
  } catch (_) {
    // Si la base n'a pas encore de tables au premier lancement
  }
  RappelSurveillance.instance.demarrer();

  runApp(const StudyLifeApp());
}

class StudyLifeApp extends StatelessWidget {
  const StudyLifeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudyLife',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      initialRoute: '/emploi',
      routes: {
        '/emploi': (_) => const EmploiDuTempsPage(),
        '/emploi/nouveau': (_) => const EmploiEditeurPage(),
        '/emploi/editeur': (ctx) {
          final id = ModalRoute.of(ctx)!.settings.arguments as int?;
          return EmploiEditeurPage(idEvenement: id);
        },
        '/emploi/detail': (ctx) {
          final id = ModalRoute.of(ctx)!.settings.arguments as int;
          return EmploiDetailPage(idEvenement: id);
        },
        '/emploi/reglages': (_) => const ReglagesRappelsPage(),
      },
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        onPrimary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      cardColor: AppColors.card,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        iconTheme: IconThemeData(color: AppColors.primary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary.withAlpha(76)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.textSecondary.withAlpha(76)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: TextStyle(color: AppColors.textSecondary.withAlpha(128)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.primary.withAlpha(51),
        labelStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
        side: BorderSide(color: AppColors.textSecondary.withAlpha(76)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
