import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_estudos/main.dart';
import 'package:app_estudos/state/estudos_controller.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await estudosController.inicializar();
  });

  testWidgets('renderiza 5 abas, Cronometro explicito, Dados e aba Mentor offline',
      (tester) async {
    await tester.pumpWidget(const MeuApp());
    await tester.pumpAndSettle();

    // Aba 1: Foco com botão explícito e status pill
    expect(find.text('PRONTO PARA INICIAR'), findsOneWidget);
    expect(find.text('Iniciar Foco'), findsOneWidget);
    expect(find.text('Definir meta diária'), findsOneWidget);

    // Todas as 5 labels visíveis na BottomNavigationBar
    expect(find.text('Foco'), findsWidgets);
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Revisões'), findsOneWidget);
    expect(find.text('Dados'), findsOneWidget);
    expect(find.text('Mentor'), findsOneWidget);

    // Iniciar foco -> muda para EM FOCO e exibe Pausar + Finalizar e Salvar
    await tester.tap(find.text('Iniciar Foco'));
    await tester.pump();
    expect(find.text('EM FOCO'), findsOneWidget);
    expect(find.text('Pausar'), findsOneWidget);
    expect(find.text('Finalizar e Salvar'), findsOneWidget);

    // Pausar -> muda explicitamente para PAUSADO e Retomar
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(find.text('PAUSADO'), findsOneWidget);
    expect(find.text('Retomar'), findsOneWidget);

    // Navegar para Dados e verificar indicador neutro '—' quando 0 questões
    await tester.tap(find.text('Dados'));
    await tester.pumpAndSettle();
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Questões & Precisão'), findsOneWidget);
    expect(find.text('Tempo de Estudo'), findsOneWidget);

    // Navegar para Mentor e verificar layout clean (sem cards offline) + sugestões
    await tester.tap(find.text('Mentor'));
    await tester.pumpAndSettle();
    expect(find.text('Como posso ajudar hoje?'), findsOneWidget);
    expect(find.text('Configurar chave gratuita Gemini'), findsOneWidget);
    expect(find.text('Sugestões'), findsOneWidget);
    expect(find.text('Outras'), findsOneWidget);
    expect(find.text('Diagnóstico Rápido'), findsNothing);
  });
}
