import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presentme/main.dart';

void main() {
  testWidgets('PresentMeApp renders navigation shell', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: PresentMeApp(),
      ),
    );
    expect(find.text('PresentMe • Today'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Setup'), findsOneWidget);
  });
}
