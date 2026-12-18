import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:asistente_academico/app.dart';
import 'package:asistente_academico/providers/auth_provider.dart';

import 'fake_auth_service.dart';

void main() {
  testWidgets('Sin sesión, la app abre en la pantalla de login', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(FakeAuthService()),
        child: const AsistenteAcademicoApp(),
      ),
    );

    // Elementos del login
    expect(find.text('Ingresar'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);
  });
}