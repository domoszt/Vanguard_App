## 🧠 Vanguard v2.1.0 — Mentor IA Híbrido & Memória Persistente

### ✨ Novidades Principais
- **Nova 5ª aba `Mentor` (IA Híbrida):**
  - **Diagnóstico Rápido 100% Offline:** cards automáticos de *Foco de Hoje*, *Ponto de Dificuldade* e *Equilíbrio do Mês* disponíveis mesmo sem internet.
  - **Chat com IA (Google Gemini API):** responde perguntas abertas com base exclusiva em um dossiê exato pré-calculado dos seus dados reais de estudo (mês atual, 7d, 30d, geral, piores matérias/assuntos, revisões atrasadas, ofensiva, meta e observações).
  - **Respostas Visuais Formatadas:** renderização rica nativa com títulos em destaque, **negrito**, listas estruturadas, emojis estratégicos e botão **Copiar** em cada resposta.
  - **18 Sugestões Práticas Rotativas:** 5 sugestões variadas exibidas por vez + botão **`Outras`** para sortear novas perguntas úteis na hora.
  - **Memória Persistente do Mentor:** aprende automaticamente suas preferências e padrões de estudo e os lembra mesmo após a limpeza automática de 24h do chat — com painel dedicado (**🧠 Memória do Mentor**) para visualizar, adicionar ou remover qualquer item.
  - **Histórico Temporário (24h):** conversas expiram automaticamente após 24 horas para manter o contexto sempre atual e o app leve.
  - **Blindagem Completa:** resposta instantânea offline quando a base está vazia, modelo rápido (`gemini-flash-lite-latest`) com auto-descoberta em caso de `404` e fallback inteligente offline se a conexão cair.
- **Navegação Atualizada para 5 Abas:** rótulos curtos e legíveis em telas mobile (`Foco` | `Histórico` | `Revisões` | `Dados` | `Mentor`).

### ⚙️ Engenharia & Qualidade
- Permissão `INTERNET` adicionada ao `AndroidManifest.xml` para suporte completo no APK de release.
- Chave da Gemini API armazenada exclusivamente no aparelho (nunca versionada no Git e excluída do Backup).
- `flutter analyze`: **0 issues** e **23 testes automatizados** passando no CI.
