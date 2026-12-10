import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/main.dart';

void main() {
  testWidgets('shows an explicit setup message when Firebase is unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SchoolManagementApp(
        firebaseInitializationError: 'Firebase app is not configured.',
      ),
    );

    expect(find.text('Connect your Firebase project'), findsOneWidget);
    expect(find.text('Firebase app is not configured.'), findsOneWidget);
  });
}
