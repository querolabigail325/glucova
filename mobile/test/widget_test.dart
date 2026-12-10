import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:glucova/app.dart';
import 'package:glucova/features/auth/data/session.dart';

void main() {
  testWidgets('La bienvenida permite iniciar sesión', (tester) async {
    session.ready = true;
    await tester.pumpWidget(const ProviderScope(child: GlucovaApp()));
    await tester.pumpAndSettle();
    expect(find.text('Tu salud, un día a la vez.'), findsOneWidget);
    await tester.ensureVisible(find.text('Iniciar sesión'));
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Correo de prueba'), findsOneWidget);
  });
}
