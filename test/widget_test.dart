import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:presentme/main.dart';

void main() {
  testWidgets('HomeShell renders navigation shell', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: HomeShell()),
      ),
    );
    expect(find.text('PresentMe • Today'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Setup'), findsOneWidget);
  });
}
