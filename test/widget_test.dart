import 'package:flutter_test/flutter_test.dart';
import 'package:studylife/main.dart';

void main() {
  testWidgets('StudyLife app smoke test', (WidgetTester tester) async {
    // Juste vérifier que l'app démarre sans crash
    await tester.pumpWidget(const StudyLifeApp());
    expect(find.byType(StudyLifeApp), findsOneWidget);
  });
}
