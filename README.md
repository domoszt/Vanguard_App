# 🦅 Vanguard - Gestor Tático de Estudos

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![Dart](https://img.shields.io/badge/dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white)
![Open Source](https://img.shields.io/badge/Open_Source-100%25-brightgreen.svg?style=for-the-badge)

O **Vanguard** é um Centro de Operações completo para gestão de tempo e análise de desempenho, desenvolvido especificamente para estudantes de alto rendimento, concurseiros e candidatos a exames de extrema exigência.

Construído do zero em **Flutter**, o Vanguard foca-se na disciplina, retenção de conhecimento e blindagem contra distrações.

---

## 🚀 Funcionalidades de Elite

O aplicativo é dividido em 4 frentes principais de operação, perfeitamente sincronizadas:

- ⏱️ **Foco (Cronômetro Tático):** Registro de tempo em tempo real com **HUD de Meta Diária**. Defina sua meta de horas, inicie a sessão e acompanhe a barra de progresso visual (com indicador de excedente em modo de superação).
- 📅 **Histórico:** Registro detalhado de todas as sessões. Consulte o que estudou (Teoria, Questões, Simulados), quantas questões resolveu e sua taxa de acertos.
- 🔄 **Sistema de Revisões:** Radar de revisões espaçadas (24h, 7d e 30d) para garantir que o conhecimento não se perca com o tempo.
- 📊 **Análise de Desempenho:** Gráficos e estatísticas sobre o seu progresso diário, semanal e mensal. Saiba exatamente onde está investindo o seu tempo.

### 🛡️ Ferramentas Exclusivas
- **Modo Prova:** Um simulador implacável para dias de teste. Sem pausas, apenas foco total.
- **Segurança de Dados Offline:** Sistema de *Exportar/Importar Backup* em Base64. Seus dados são seus, armazenados localmente (`SharedPreferences`), sem necessidade de internet.
- **Adição Manual:** Esqueceu de ligar o cronômetro? O painel de adição manual permite inserir sessões passadas com autocomplete inteligente de matérias e assuntos.

## 🛠️ Tecnologias Utilizadas

- **[Flutter](https://flutter.dev/):** Framework UI para compilação nativa.
- **[Dart](https://dart.dev/):** Linguagem de programação.
- **[Shared Preferences](https://pub.dev/packages/shared_preferences):** Armazenamento local leve e assíncrono para a base de dados do utilizador.
- **Arquitetura Reativa:** Utilização de `ValueNotifier` para sincronização em tempo real entre as várias abas sem quebrar o estado da aplicação.