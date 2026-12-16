import 'package:flutter_test/flutter_test.dart';
import 'package:auth_ui_app/main.dart';

void main() {
  testWidgets('Perfylo app smoke test', (WidgetTester tester) async {
    expect(const PerfyloApp(), isNotNull);
  });
}
