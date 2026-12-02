# Issue Template: Ação do usuário

name: Ação do usuário
description: Solicita que o usuário execute um comando na sessão real e devolva o resultado.
labels: ["needs-user-run"]

body:
  - type: textarea
    id: comando
    attributes:
      label: Comando a executar
      description: O comando exato que o usuário deve rodar no Konsole
      placeholder: ./scripts/test-ui-session.sh dpdviewer --report test-results/manual-rodada7.md
    validations:
      required: true

  - type: textarea
    id: onde
    attributes:
      label: Onde executar
      description: Exemplo: sessão KDE real, Konsole, diretório do port
    validations:
      required: true

  - type: textarea
    id: resultado
    attributes:
      label: Resultado esperado
      description: O que o usuário deve observar e devolver ao agente
    validations:
      required: true

  - type: textarea
    id: arquivos
    attributes:
      label: Arquivos a devolver
      description: Quais arquivos de log/relatório o usuário deve compartilhar
    validations:
      required: true
