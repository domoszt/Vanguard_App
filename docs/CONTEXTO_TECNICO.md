# Contexto Técnico — Vanguard (`app_estudos`)

> Documento vivo mantido pelo **Guardião de Contexto** (Dev Squad). Contém apenas fatos verificados diretamente no repositório.
> Última verificação: **16/12/2026 (pós-retrabalho V2 local)**.

---

## 1. Propósito do Projeto e Plataformas-Alvo

- **Nome do produto:** Vanguard — Gestor Tático de Estudos (`name: app_estudos` no `pubspec.yaml`, `android:label="Vanguard"` no `AndroidManifest.xml`).
- **Propósito:** Aplicativo offline-first de gestão de tempo de estudos, registro de sessões (teoria, questões, simulados), revisões espaçadas (24h / 7d / 30d), modo prova sem pausas e análise de desempenho unificada.
- **Plataformas:** Mobile-first (**Android** e **iOS**), com guarda `!kIsWeb` em `main.dart`, `CronometroBackgroundService` e `TelaModoProva` permitindo prévia e auditoria em **Flutter Web**.
- **Repositório Git:**
  - Remote `origin`: `https://github.com/domoszt/Vanguard_App.git` (branch `main`).
  - Todas as alterações do retrabalho V2 estão locais, prontas para revisão e commit quando o usuário desejar.

---

## 2. Stack, Versões e Dependências

- **Flutter:** `3.44.9` (channel `stable`) / **Dart:** `3.12.2`
- **Dependências de produção (`pubspec.yaml`):**
  - `shared_preferences: ^2.5.5`
  - `vibration: ^3.1.8`
  - `flutter_foreground_task: ^11.0.3`
  *(Dependências ociosas `google_fonts` e `cupertino_icons` removidas — 18 pacotes eliminados.)*
- **CI/CD:** `.github/workflows/ci.yml` executando `flutter pub get`, `flutter analyze` e `flutter test` em pushes e PRs para `main`.
- **Android Release (`android/app/build.gradle.kts`):** preparado para assinatura de release via `android/key.properties` (ignorado no `.gitignore`), com fallback para `debug` quando o arquivo não existir localmente. `applicationId` mantido em `com.example.app_estudos` até definição final do usuário para preservar dados de instalações existentes.

---

## 3. Arquitetura Atual (V2)

```text
lib/
├── main.dart                                      # Bootstrap, guarda !kIsWeb, VanguardTheme, estudosController.inicializar()
├── core/
│   ├── theme/vanguard_theme.dart                  # Design System centralizado (WCAG AA/AAA, tokens de superfície/texto/CTAs)
│   └── utils/formatadores.dart                    # Formatação de tempo, datas seguras contra DST, pluralização e normalização
├── data/
│   └── repositories/
│       ├── sessao_repository.dart                 # CRUD por id, migração automática de dados legados, tolerância a JSON corrompido
│       ├── config_repository.dart                 # Persistência de meta_diaria_segundos
│       └── backup_service.dart                    # Backup V2 (Base64/JSON com meta + schemaVersion) + retrocompatibilidade V1 + validação estrita
├── domain/
│   └── calculadores.dart                          # CalculadorOfensiva, RadarRevisoes, CalculadorEstatisticas (puros e testáveis)
├── modelos/
│   └── sessao_estudo.dart                         # SessaoEstudo com id único, copyWith, trim, fromJson defensivo e fromBackupJson estrito
├── presentation/
│   └── widgets/campo_autocomplete.dart            # RawAutocomplete reutilizável com FocusNode/dispose gerenciados
├── servicos/
│   └── cronometro_background_service.dart         # Foreground Service resiliente (try/catch) + persistência do Modo Prova
├── state/
│   └── estudos_controller.dart                    # ChangeNotifier Single Source of Truth em memória (substitui notificadorVanguard)
├── telas/
│   ├── tela_base.dart                             # Shell 4 abas (labels sempre visíveis, botão +, Drawer, Meta Diária, Backup com preview)
│   ├── tela_cronometro.dart                       # Aba 1 redesenhada (status pill, Play/Pause explícito, ValueListenableBuilder, HUD clicável)
│   ├── tela_historico.dart                        # Aba 2 (seletor segmentado, Heatmap com dias e navegação de meses, edição validada por id)
│   ├── tela_revisoes.dart                         # Aba 3 (badges de atraso, Desfazer na SnackBar, Próximas Revisões)
│   ├── tela_desempenho.dart                       # Aba 4 unificada (Questões & Precisão + Tempo de Estudo, filtro 7d/30d/Tudo)
│   ├── tela_modo_prova.dart                       # Modo Prova blindado (presets, PopScope, persistência em background, questões opcionais)
│   └── painel_adicionar_manual.dart               # Registro manual com drag handle, botão X, digitsOnly e erros inline
└── utilidades/
    └── gerador_cores.dart                         # Paleta determinística por matéria
```

*(A tela duplicada `lib/telas/tela_estatisticas.dart` foi unificada em `lib/telas/tela_desempenho.dart` e removida.)*

---

## 4. Estado Real de Build, Linter e Testes

- **`flutter analyze`:** **0 issues** (`No issues found!`, exit code `0`).
- **`flutter test`:** **13/13 testes passando** (exit code `0`):
  - `test/data/data_layer_test.dart` (7 testes: ID único, trim, migração legada, colisão de timestamp BUG-01, backup V2/V1 e rejeição de payloads corrompidos BUG-02).
  - `test/domain/domain_and_state_test.dart` (5 testes: ofensiva com 0s, revisões sem empilhamento, normalização case-insensitive e matéria com `:`, sincronização Revisões ↔ Histórico BUG-05 + Desfazer).
  - `test/widget/app_smoke_test.dart` (1 teste de widget validando 4 abas, botão Iniciar Foco, estados EM FOCO / PAUSADO e indicador neutro `—` em Desempenho).
