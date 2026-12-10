import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:glucova/app.dart';

void main() {
  testWidgets('GLUCOVA muestra la pantalla inicial', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: GlucovaApp()));

    expect(find.text('Bienvenido a GLUCOVA'), findsOneWidget);

    expect(find.text('Continuar'), findsOneWidget);
  });
}
