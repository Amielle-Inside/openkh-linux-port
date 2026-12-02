# Diagnóstico de CI

## Erro encontrado

### PR #4 `fix(ci-green)` — Job `build-and-test (10.0.x)`

**Erro:** `error: can't open patch 'OpenKh.Tools.ModManager/../../../patches/modmanager-linux/*.patch': No such file or directory`

**Comando que falhou:** `git apply ../../../patches/modmanager-linux/*.patch || true`

**Causa:** O CI faz `cd upstream-modmanager/OpenKh.Tools.ModManager` e depois tenta aplicar patches com o caminho relativo `../../../patches/...`, que não resolve corretamente a partir do diretório do submódulo. Além disso, o `|| true` escondia o erro.

**Job:** https://github.com/Amielle-Inside/openkh-linux-port/actions/runs/46814970850/job/143234230031

### PR #3 `fix(repo-hygiene)` — Job `build-and-test (10.0.x)`

**Erro:** `MSBUILD : error MSB1003: Specify a project or solution file.` (comando `dotnet test tests/ -c Release --no-build`)

**Job:** https://github.com/Amielle-Inside/openkh-linux-port/actions/runs/46814758353

## Correção aplicada

No `.github/workflows/ci.yml` (branch `fix/ci-green`):

1. **`fail-fast: false`** na matriz: um job com falha não cancela o outro, permitindo ver o resultado de ambas as versões do .NET.
2. **Build dos projetos de teste** antes de executar `dotnet test`:
   - `dotnet build tests/OpenKh.Gui.Tests/... -c Release`
   - `dotnet build tests/OpenKh.Gui.HeadlessTests/... -c Release`
3. **`dotnet test` aponta para os projetos específicos** (sem `--no-build`):
   - `dotnet test tests/OpenKh.Gui.Tests/OpenKh.Gui.Tests.csproj -c Release`
   - `dotnet test tests/OpenKh.Gui.HeadlessTests/OpenKh.Gui.HeadlessTests.csproj -c Release`
4. **Build do Caminho A (ModManager PR #1288)** com patches no job 10.0.x:
   - `bash scripts/apply-patches.sh upstream-modmanager`
   - `dotnet build upstream-modmanager/... -c Release -r linux-x64 --self-contained true`

## Status

| Item | Status |
|------|--------|
| fail-fast: false | ✅ Corrigido |
| Build dos projetos de teste | ✅ Corrigido |
| dotnet test sem --no-build | ✅ Corrigido |
| Build do Caminho A com patches | ✅ Adicionado |
| CI verde | ⏳ Aguardando execução no GitHub Actions |

## Próximo passo

Aguardar a execução do CI no PR #4 (`fix/ci-green`) e confirmar que o job `build-and-test` está verde para ambas as matrizes (8.0.x e 10.0.x).
