## ✨ Vanguard v2.2.0 — Mentor Clean, Escopo Ampliado & Resiliência

### 🎯 Novidades Principais
- **Aba `Mentor` totalmente redesenhada (Clean & Chat-First):**
  - Removidos os cards genéricos do topo para deixar a tela leve, espaçosa e focada na conversa.
  - Barra superior discreta com ações rápidas (*Nova conversa*, *Memória do Mentor* e *Chave da IA*).
  - Respostas com **estilo editorial minimalista**: sem excesso de emojis, títulos com barrinha azul discreta e hierarquia tipográfica limpa entre negrito e corpo de texto.
- **Mais Liberdade no Mentor (Estudos + Concursos):**
  - Além de analisar seus dados reais no Vanguard, o Mentor agora responde sobre **concursos, vestibulares, editais, bancas, conteúdos programáticos, datas de provas e estratégias de estudo** — inclusive quando ainda não há sessões registradas — mantendo a recusa apenas para assuntos aleatórios fora de estudos.
  - **Busca em tempo real no Google sob demanda:** perguntas sobre datas, editais e concursos acionam `google_search` na Gemini API (com fallback automático para modo rápido caso o plano gratuito recuse ou demore).
- **Failover Automático de Modelos:**
  - Proteção contra sobrecarga (`HTTP 503`), cota (`429`) e modelos descontinuados (`404`): alterna automaticamente entre `gemini-flash-lite-latest`, `gemini-flash-latest` e outros modelos ativos da sua chave.

### ⚙️ Engenharia & Release
- Workflow de Release preparado para assinatura fixa via GitHub Secrets (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`).
- `flutter analyze`: **0 issues** e **23/23 testes automatizados** passando.
