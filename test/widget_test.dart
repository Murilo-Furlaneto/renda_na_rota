import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:renda_na_rota/main.dart';

void main() {
  testWidgets('navega entre as telas de login, cadastro e recuperação', (
    tester,
  ) async {
    await tester.pumpWidget(const RendaNaRotaApp());
    await tester.pumpAndSettle();

    expect(find.text('Entrar na conta'), findsOneWidget);

    await tester.tap(find.text('Esqueceu a senha?'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar Senha'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Entrar na conta'), findsOneWidget);

    await tester.ensureVisible(find.text('Cadastre-se'));
    await tester.tap(find.text('Cadastre-se'));
    await tester.pumpAndSettle();
    expect(find.text('Criar conta'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Entrar na conta'), findsOneWidget);
  });
}
