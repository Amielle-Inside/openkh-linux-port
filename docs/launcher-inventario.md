# Inventário do Launcher upstream (OpenKh.Tools.Launcher)

Fonte: `openkh-source/OpenKh.Tools.Launcher/` (WPF, net8.0-windows, UseWPF=true)

## Telas e botões

| Tela | Botões/Ações | Observações para port Linux |
|------|-------------|------------------------------|
| Home | "Open Mod Manager" (abre ModsManager), "Create Desktop Shortcut", "Browse Modding Tools" | Mod Manager abre via `.sh` do modmanager. Shortcut = não aplicável (Linux .desktop já existe). Browse = abre pasta `dist/`. |
| Tools (lista) | Busca, "Open Apps Folder", abrir cada tool duplo-clique, favoritar (★/☆) | Lista vem de `dist/apps.json`. "Open Apps Folder" = abrir `dist/` com xdg-open. |
| Rodapé | "Check for Updates", "Documentation", versão | Updates = opcional (Octokit), não bloqueante. Documentation = xdg-open para openkh.dev. |

## Serviços e classes upstream

| Classe | Função | Port Linux |
|--------|--------|------------|
| `OpenkhInstallation` | Detecta diretório de instalação do OpenKH | Não aplicável (port Linux usa `dist/` e `~/.config/OpenKh`) |
| `OpenkhUpdateCheckerService` | Verifica atualizações via Octokit (GitHub) | Opcional, não bloqueante, timeout curto |
| `OpenkhUpdateProceederService` | Baixa e instala atualizações (ZIP) | Não implementado no port |
| `DesktopShortcutService` | Cria atalho na área de trabalho | Não aplicável (Linux usa .desktop) |

## Chamadas de rede

- **Octokit** (GitHub API): verificar atualizações do OpenKH. Opcional, não bloqueante.
- Sem outras chamadas de rede no Launcher.

## Uso de registro/caminhos Windows

- `OpenKh.Tools.ModsManager.exe` como caminho do Mod Manager → substituído por `dist/modmanager/openkh-modmanager.sh`
- `Apps/` pasta com executáveis `OpenKh.Tools.*.exe` → substituído por `dist/apps.json` + launchers `.sh`
- `launcher-favorites.txt` → `~/.config/OpenKh/launcher-favorites.json` (XDG)
- `Process.Start` com `UseShellExecute = true` → `Process.Start` com `UseShellExecute = false`, chamando o `.sh` diretamente

## Diferenças principais para o port Linux

1. **Sem `net8.0-windows`/`UseWPF`** → Avalonia 12.2.0, `net8.0`
2. **Sem `Octokit` obrigatório** → opcional, tente/catch, nunca travar startup
3. **Sem registro do Windows** → config XDG em `~/.config/OpenKh/`
4. **Launcher de apps via `.sh`** → `Process.Start("/bin/bash", ["launcher.sh", "--backend", "auto"])` ou direto o `.sh`
5. **Manifesto `dist/apps.json`** → gerado por `make publish` / `scripts/gen-manifest.sh`
6. **Clipboard** → `IClipboardService` do port (wl-copy/wl-paste fallback)
7. **URLs** → `IUrlService` (xdg-open)

## Apps mapeados no launcher upstream (ToolDescriptions)

BarEditor, BbsEventTableEditor, BbsMapStudio, ImageViewer, IdxImg, Kh2BattleEditor, Kh2MapStudio, Kh2MdlxEditor, Kh2MsetEditor, Kh2ObjectEditor, Kh2SystemEditor, Kh2TextEditor, LayoutEditor, MissionEditor, ObjentryEditor.

No port Linux, apenas `dpdviewer` está `ready`. O resto é `planned` (não portado ainda).
