# Paridade do ModsManager - Caminho A (PR #1288) vs Caminho B (port próprio)

Baseado no checklist do PR #1288. Cada item tem duas colunas separadas:
- **Presente no código:** o recurso existe no código-fonte (verificado por grep/leitura).
- **Validado:** o recurso foi executado na sessão real com log, código de saída 0 e screenshot aprovado.

Sem validação na sessão real, nenhum item recebe ✅ na coluna "Validado", independentemente de estar presente no código.

## Resumo

|| Item | Presente no código (Caminho A) | Validado (sessão real) | Presente no código (Caminho B) | Validado (sessão real) | Notas |
|----------|--------|--------------------------------|--------------------------|----------------------------|--------------------------|-------|
| Janela principal | `Views/MainView.axaml` | ❌ não validado | `src/OpenKh.Gui.ModsManager/` | ❌ não validado | Ambos compilam e abrem headless |
| Wizard (caminho do jogo, Panacea, LuaBackend) | `Views/SetupWizardView.axaml`, `ViewModels/WizardViewModel.cs`, `Wizard/WizardPanaceaSetup.axaml` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem wizard completo |
| Instalação de Panacea/LuaBackend fora do wizard | `Services/PackageService.cs`, `Views/SetupWizardView.axaml.cs` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem botão "Install Panacea for Linux" |
| Instalação de mods por ZIP | `Services/ModService.cs` (ZipFile/ZipArchive) | ❌ não validado | `Services/ModService.cs` (Path.GetFullPath) | ❌ não validado | Ambos extraem ZIP; A sem proteção Zip Slip validada |
| Instalação de mods por Git | `Services/GitService.cs` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem suporte a Git/URL |
| Instalação por KHPCPATCH/scripts Lua | `Wizard/WizardScriptSetup.axaml` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A suporta |
| Metadados de mods | `Controls/ModDetailsControl.axaml` | ❌ não validado | ⚠️ parcial | ❌ não validado | Ambos têm metadados básicos |
| Ordem dos mods (memória da ordem) | `Controls/ModListControl.axaml` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem ordenação |
| Ativar/desativar mods | `Controls/ModStatusControl.axaml` | ❌ não validado | ✅ presente | ❌ não validado | Ambos têm |
| Remover mods | `Controls/ModListControl.axaml` | ❌ não validado | ✅ presente | ❌ não validado | Ambos têm |
| Abrir pasta do mod | não localizado no código | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A pode ter |
| Invalidar builds (voltar ao vanilla) | não localizado no código | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A pode ter |
| Atualizações de mods | não localizado no código | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A pode ter |
| Construir mods (PC com/sem extração) | Referência `OpenKh.Patcher` no csproj | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem OpenKh.Patcher |
| Regiões JP/WW | não localizado no código | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A pode suportar |
| Execução do jogo | `Wizard/WizardDirectLaunch.axaml` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A executa via Steam/Proton |
| Catálogo online | `Views/CatalogView.axaml`, `Services/DialogService.cs` (Octokit) | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem Octokit (GitHub) |
| Profiles | `Services/PathService.cs` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem Profiles |
| Status bar | não localizado no código | ❌ não validado | ✅ presente | ❌ não validado | Caminho B tem |
| Diálogos de progresso e erro | `Dialogs/ProgressDialog.axaml`, `Dialogs/MessageDialog.axaml` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A tem |
| Execução nativa Linux | Self-contained net10.0 | ❌ não validado | Self-contained net8.0 | ❌ não validado | Ambos publicam self-contained |
| Execução do jogo via Steam/Proton | `Wizard/WizardDirectLaunch.axaml.cs` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A detecta Steam |
| Detecção de caminho Steam | `Services/PathService.cs` (libraryfolders.vdf) | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A detecta bibliotecas Steam |
| Prefixo Wine/Proton | `Services/InjectorService.cs` | ❌ não validado | ❌ ausente | ❌ não validado | Caminho A gerencia prefixo |
| Teste Zip Slip (segurança) | `Services/ModService.cs` (ZipFile) | ❌ não validado | `Services/ModService.cs` (Path.GetFullPath + validação) | ✅ teste xUnit automatizado | Caminho A não tem proteção Zip Slip validada; Caminho B tem teste automático |

## Paridade por caminho (presente no código)

|| Caminho | Itens presentes | Total | Percentual presente |
|---------|-----------|-----------------|-------|---------------------|
| Caminho A (PR #1288) | ~22 de 27 | 27 | ~81% |
| Caminho B (port próprio) | ~9 de 27 | 27 | ~33% |

## Paridade por caminho (validado na sessão real)

|| Caminho | Itens validados | Total | Percentual validado |
|---------|-----------|-----------------|-------|---------------------|
| Caminho A (PR #1288) | 0 de 27 | 27 | 0% |
| Caminho B (port próprio) | 0 de 27 | 27 | 0% |

**Nenhum item está validado na sessão real para nenhum dos caminhos.** A validação requer execução na sessão KDE do usuário com log, código de saída 0 e screenshot aprovado.

## Roteiro de validação do Caminho A

Todos os passos rodam com `HOME` e `XDG_CONFIG_HOME` temporários, sem tocar na pasta real do jogo:

1. **Abrir a janela principal** (os 3 backends: wayland, x11, auto) e o wizard.
2. **Instalar um mod ZIP de fixture** em pasta temporária.
3. **Testar Zip Slip** com ZIP malicioso (`../fora.txt`, `/tmp/fora.txt`, symlink com atributo Unix `0xA000`): nada pode ser escrito fora da pasta do mod. Se o A for vulnerável, **não promover**; aplicar `patches/modmanager-ziputil.patch`.
4. **Detecção de bibliotecas Steam** usando um `libraryfolders.vdf` falso (inclusive uma biblioteca em `/run/media/system/consoles/steamapps/`).
5. **Instalação de Panacea para Linux** em pasta temporária.
6. **"Executar o jogo" em modo dry-run:** imprimir o comando que seria executado, sem iniciar o jogo.

## Critério mínimo para ✅ (Caminho A)

O ModsManager (Caminho A) só passa a `✅` na coluna "Validado" quando todos os itens 1 a 6 acima tiverem evidência de log na sessão real. Até lá, o Caminho A é "candidato", não "preferido".

## Critério mínimo para ✅ (Caminho B)

O ModsManager (Caminho B) já tem o teste L1 de Zip Slip automatizado (xUnit). A validação L4 ainda requer sessão real.
