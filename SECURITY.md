# Política de Segurança

## Versões suportadas

| Versão | Suportada |
|--------|-----------|
| main   | ✅        |

## Reportar uma vulnerabilidade

Não abra issues públicas para vulnerabilidades de segurança. Entre em contato
com a mantenedora através dos canais do projeto.

## Segredos

- Nunca commitar tokens, senhas ou chaves privadas.
- O token do GitHub nunca deve aparecer em logs, variáveis de ambiente impressas,
  commits, issues ou PRs.
- Logs e relatórios incluem apenas uma lista fixa de variáveis:
  `WAYLAND_DISPLAY`, `DISPLAY`, `XDG_RUNTIME_DIR`, `XDG_SESSION_TYPE`, `OPENKH_*`.
- Uma varredura de segredos roda no CI (`docs-lint.yml`) antes de cada push.
