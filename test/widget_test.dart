import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:garasin_app/main.dart';

void main() {
  testWidgets('GARASIN app boots to splash screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: GarasinApp()));
    await tester.pump();

    // Splash shows the brand tagline.
    expect(find.text('Solusi Servis Kendaraan Indonesia'), findsOneWidget);

    // Let the splash timer fire and navigate to the login screen so no
    // pending timers remain when the test tears down.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Welcome Back 👋'), findsOneWidget);
  });
}
