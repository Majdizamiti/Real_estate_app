import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reale_state/utils/app_localizations.dart';
import 'package:reale_state/utils/formatters.dart';

Future<BuildContext> _pumpContext(WidgetTester tester, Locale locale) async {
  late BuildContext captured;
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('fr'), Locale('ar')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) {
          captured = context;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return captured;
}

void main() {
  testWidgets('prices and integers use locale grouping (en)', (tester) async {
    final context = await _pumpContext(tester, const Locale('en'));

    expect(formatPrice(context, 267000), 'TND 267,000');
    expect(formatPrice(context, 780000), 'TND 780,000');
    expect(formatInteger(context, 10000), '10,000');
    expect(formatInteger(context, 2000), '2,000');
  });

  testWidgets('day headers use real calendar days (en)', (tester) async {
    final context = await _pumpContext(tester, const Locale('en'));
    final now = DateTime.now();

    expect(
      chatDayHeader(context, now.millisecondsSinceEpoch),
      'Today',
    );
    expect(
      chatDayHeader(
        context,
        now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
      ),
      'Yesterday',
    );
    // An older date renders as a full localized date containing the year.
    expect(
      chatDayHeader(
        context,
        DateTime(2025, 5, 3).millisecondsSinceEpoch,
      ),
      contains('2025'),
    );
    // Conversation-list smart timestamp: yesterday stays textual.
    expect(
      formatSmartTimestamp(
        context,
        now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
      ),
      'Yesterday',
    );
    expect(formatSmartTimestamp(context, 0), '');
  });

  testWidgets('French prices keep the TND symbol with grouped digits',
      (tester) async {
    final context = await _pumpContext(tester, const Locale('fr'));

    final price = formatPrice(context, 267000);
    expect(price, contains('TND'));
    expect(price, contains('267'));
    expect(
      chatDayHeader(context, DateTime.now().millisecondsSinceEpoch),
      "Aujourd'hui",
    );
  });
}
