# 🦅 Vanguard — Gestor Tático de Estudos

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![Dart](https://img.shields.io/badge/dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white)
![Version](https://img.shields.io/badge/version-2.1.0-4DA6FF?style=for-the-badge)
![Open Source](https://img.shields.io/badge/Open_Source-100%25-brightgreen.svg?style=for-the-badge)

O **Vanguard** é um aplicativo offline-first de gestão de tempo, revisões espaçadas, análise de desempenho e mentoria por IA desenvolvido em **Flutter** para estudantes de alto rendimento, vestibulandos e concurseiros.

---

## 🚀 As 5 Frentes do Vanguard (`v2.1.0`)

- ⏱️ **Foco (Cronômetro Tático):** contagem em tempo real com **HUD de Meta Diária** clicável, status visual explícito (`PRONTO`, `EM FOCO`, `PAUSADO`), funcionamento em segundo plano e **notificação interativa** com botão *Pausar / Retomar* direto da tela de bloqueio.
- 📅 **Histórico:** visão por **7 dias**, **Heatmap mensal** com navegação entre meses ou **Tudo**, contagem de ofensiva (inclusive em sessões só-questões), paleta ampliada de **28 cores distintas** por matéria e edição completa validada.
- 🔄 **Revisões (24h / 7d / 30d):** radar automático de revisões vencidas com badges de atraso, botão **Desfazer** ao concluir e painel de **Próximas Revisões (7 dias)**.
- 📊 **Dados (Desempenho Unificado):** filtro de período (`7 dias | 30 dias | Tudo`) combinando **Questões & Precisão** (gráficos de barras/linhas + Raio-X por Matérias e Assuntos) e **Tempo de Estudo** (gráfico de pizza + ranking por matéria).
- 🧠 **Mentor (IA Híbrida + Memória Persistente):**
  - **Diagnóstico Rápido 100% Offline:** cards automáticos (*Foco de Hoje*, *Ponto de Dificuldade* e *Equilíbrio do Mês*) disponíveis mesmo sem internet.
  - **Chat Inteligente (Gemini API):** analisa um dossiê exato pré-calculado dos seus dados para responder perguntas abertas com respostas visuais formatadas, sugestões práticas rotativas (`Outras`) e histórico efêmero que limpa automaticamente em 24h.
  - **Memória do Mentor:** aprende e lembra suas preferências e padrões de estudo mesmo após o chat limpar em 24h, com painel completo para visualizar, adicionar ou remover memórias.

### 🛡️ Ferramentas Exclusivas
- **Modo Prova:** simulador regressivo sem pausas com presets rápidos (`2h`, `3h`, `4h30`, `5h`), persistência em segundo plano, proteção contra saída acidental e registro pós-prova com questões opcionais.
- **Backup Offline V2:** exportação/importação validada (inclui sessões + meta diária, retrocompatível com backups V1) com tela de confirmação antes de restaurar.
- **Adição Manual:** registro de sessões passadas por *Duração Total*, *Início e Fim* ou *Sem tempo (Só questões)* com autocomplete inteligente.

---

## 🛠️ Arquitetura e Qualidade

- **Flutter `3.44.9` / Dart `3.12.2`** em arquitetura limpa por camadas (`core`, `data`, `domain`, `state`, `presentation`).
- **Single Source of Truth:** gerenciamento central via `EstudosController` (`ChangeNotifier`) com persistência local em `SharedPreferences`.
- **CI/CD no GitHub Actions:** `flutter analyze` (0 issues), suíte de testes automatizados (`flutter test`) e publicação automática de APK por tag (`v*`).
