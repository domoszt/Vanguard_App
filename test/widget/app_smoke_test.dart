import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_estudos/main.dart';
import 'package:app_estudos/state/estudos_controller.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await estudosController.inicializar();
  });

  testWidgets('renderiza 4 abas, botao Iniciar Foco e estado pausado explicito',
      (tester) async {
    await tester.pumpWidget(const MeuApp());
    await tester.pumpAndSettle();

    // Aba 1: Cronômetro com botão explícito e status pill
    expect(find.text('PRONTO PARA INICIAR'), findsOneWidget);
    expect(find.text('Iniciar Foco'), findsOneWidget);
    expect(find.text('Definir meta diária'), findsOneWidget);

    // Todas as 4 labels visíveis na BottomNavigationBar
    expect(find.text('Cronômetro'), findsWidgets);
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Revisões'), findsOneWidget);
    expect(find.text('Desempenho'), findsOneWidget);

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

    // Navegar para Desempenho e verificar indicador neutro '—' quando 0 questões
    await tester.tap(find.text('Desempenho'));
    await tester.pumpAndSettle();
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Questões & Precisão'), findsOneWidget);
    expect(find.text('Tempo de Estudo'), findsOneWidget);
  });
}
