import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_2/core/theme/app_theme.dart';
import 'package:luma_2/core/widgets/widgets.dart';

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );
}

void main() {
  group('AmountText', () {
    testWidgets('formats positive income with + prefix and secondary color', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(const AmountText(amount: 150000, isIncome: true)),
      );

      final textFinder = find.text('+Rp 150.000');
      expect(textFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.style?.color, AppTheme.lightTheme.colorScheme.secondary);
    });

    testWidgets('formats expense with - prefix and tertiary color', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(const AmountText(amount: 50000, isIncome: false)),
      );

      final textFinder = find.text('-Rp 50.000');
      expect(textFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.style?.color, AppTheme.lightTheme.colorScheme.tertiary);
    });

    testWidgets('formats neutral amount without sign prefix', (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(const AmountText(amount: 1250000)),
      );

      expect(find.text('Rp 1.250.000'), findsOneWidget);
    });
  });

  group('LumaCard', () {
    testWidgets('renders child and triggers onTap callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          LumaCard(
            onTap: () => tapped = true,
            child: const Text('Kartu Keuangan'),
          ),
        ),
      );

      expect(find.text('Kartu Keuangan'), findsOneWidget);
      await tester.tap(find.text('Kartu Keuangan'));
      expect(tapped, isTrue);
    });
  });

  group('LumaButton', () {
    testWidgets('triggers onPressed when enabled and hides text when loading', (
      tester,
    ) async {
      var pressed = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          LumaButton(text: 'Masuk', onPressed: () => pressed = true),
        ),
      );

      await tester.tap(find.text('Masuk'));
      expect(pressed, isTrue);

      await tester.pumpWidget(
        _wrapWithTheme(
          const LumaButton(text: 'Masuk', isLoading: true, onPressed: null),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Masuk'), findsNothing);
    });
  });
}
