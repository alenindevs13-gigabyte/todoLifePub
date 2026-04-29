import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// One-time setup for widget tests (avoid per-test [initializeDateFormatting] cost).
Future<void> initWidgetTestBinding() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru_RU');
}

/// Faster than default [WidgetTester.pumpAndSettle] by advancing the clock in
/// larger steps (fewer frame iterations for route/sheet animations).
Future<int> pumpSettleFast(
  WidgetTester tester, {
  Duration step = const Duration(milliseconds: 200),
  Duration timeout = const Duration(seconds: 12),
}) {
  return tester.pumpAndSettle(step, EnginePhase.sendSemanticsUpdate, timeout);
}
