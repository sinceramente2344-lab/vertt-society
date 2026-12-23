# Vertt SSociety - instalador para Windows (Python 3.9+, zero dependencias)
# Uso: irm https://raw.githubusercontent.com/piortdevofc/vertt-ssociety/main/install.ps1 | iex
#
# Variaveis de ambiente opcionais:
#   VERTT_INSTALL_DIR  pasta de instalacao (default: %LOCALAPPDATA%\VerttSSociety)
#   VERTT_BIN_DIR      pasta do comando vertt (default: %USERPROFILE%\.vertt\bin)
#   VERTT_REPO         repo GitHub (default: piortdevofc/vertt-ssociety)
#   VERTT_BRANCH       branch (default: main)
#   VERTT_NO_SETUP=1   pula o "vertt setup" (teste de rotas do modelo)

$ErrorActionPreference = 'Stop'

$Repo = if ($env:VERTT_REPO) { $env:VERTT_REPO } else { 'piortdevofc/vertt-ssociety' }
$Branch = if ($env:VERTT_BRANCH) { $env:VERTT_BRANCH } else { 'main' }
$InstallDir = if ($env:VERTT_INSTALL_DIR) { $env:VERTT_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA 'VerttSSociety' }
$BinDir = if ($env:VERTT_BIN_DIR) { $env:VERTT_BIN_DIR } else { Join-Path $env:USERPROFILE '.vertt\bin' }

Write-Host ''
Write-Host '  V E R T T   S S O C I E T Y' -ForegroundColor Red
Write-Host '  agente sem censura no seu PC - o modelo pesado roda na nuvem' -ForegroundColor DarkGray
Write-Host ''

# ---------------------------------------------------------------- 1) Python 3.9+
$py = $null
$cands = @()
try {
  $p = & py -3 -c "import sys; print(sys.executable)" 2>$null
  if ($LASTEXITCODE -eq 0 -and $p) { $cands += "$p".Trim() }
} catch {}
foreach ($n in 'python', 'python3') {
  $c = Get-Command $n -ErrorAction SilentlyContinue
  if ($c -and $c.Source) { $cands += $c.Source }
}
foreach ($c in $cands) {
  if (-not $c) { continue }
  try {
    $exe = & $c -c "import sys; print(sys.executable); sys.exit(0 if sys.version_info >= (3, 9) else 1)" 2>$null
    if ($LASTEXITCODE -eq 0 -and $exe) { $py = "$exe".Trim(); break }
  } catch {}
}
if (-not $py) {
  throw 'Python 3.9+ nao encontrado. Instale em https://www.python.org/downloads/ (marque "Add python.exe to PATH") e rode o instalador de novo.'
}
$pyVer = (& $py -c "import platform; print(platform.python_version())" 2>$null)
Write-Host ("  [1/4] Python " + "$pyVer".Trim() + " -> " + $py) -ForegroundColor DarkGray

# ---------------------------------------------------------------- 2) baixar e extrair
$tmp = Join-Path $env:TEMP ('vertt-install-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force $tmp | Out-Null
$zip = Join-Path $tmp 'vertt.zip'
$url = "https://github.com/$Repo/archive/refs/heads/$Branch.zip"
Write-Host ("  [2/4] baixando " + $url) -ForegroundColor DarkGray
try {
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
  Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
} catch {
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
  throw ("falha no download do pacote: " + $_.Exception.Message)
}
try {
  Expand-Archive -Path $zip -DestinationPath (Join-Path $tmp 'x') -Force
} catch {
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
  throw ("falha ao extrair o pacote: " + $_.Exception.Message)
}
$srcDir = Get-ChildItem (Join-Path $tmp 'x') -Directory | Select-Object -First 1
if (-not $srcDir -or -not (Test-Path (Join-Path $srcDir.FullName 'vertt\__main__.py'))) {
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
  throw 'o pacote baixado nao contem o Vertt SSociety (repo/branch errados?)'
}
New-Item -ItemType Directory -Force $InstallDir | Out-Null
foreach ($item in @('vertt', 'tests', 'docs', 'README.md', 'LICENSE', 'install.ps1', 'install.sh', 'run.ps1', 'run.sh', 'vertt.cmd', 'pyproject.toml', 'Dockerfile', '.env.example')) {
  $src = Join-Path $srcDir.FullName $item
  if (-not (Test-Path $src)) { continue }
  $dst = Join-Path $InstallDir $item
  if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
  Copy-Item -Recurse -Force $src $dst
}
Get-ChildItem $InstallDir -Recurse -Directory -Filter '__pycache__' -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
Write-Host ("  [3/4] arquivos instalados em " + $InstallDir) -ForegroundColor DarkGray

# ---------------------------------------------------------------- 3) comando vertt
New-Item -ItemType Directory -Force $BinDir | Out-Null
$shim = @(
  '@echo off',
  'setlocal',
  ('set "PYTHONPATH=' + $InstallDir + ';%PYTHONPATH%"'),
  ('"' + $py + '" -X utf8 -m vertt %*')
) -join "`r`n"
Set-Content -Path (Join-Path $BinDir 'vertt.cmd') -Value ($shim + "`r`n") -Encoding OEM

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $userPath) { $userPath = '' }
$parts = @($userPath -split ';' | Where-Object { $_ })
if ($parts -notcontains $BinDir) {
  [Environment]::SetEnvironmentVariable('Path', (($parts + $BinDir) -join ';'), 'User')
  Write-Host ("  PATH do usuario atualizado com " + $BinDir) -ForegroundColor DarkGray
}
if (($env:Path -split ';') -notcontains $BinDir) { $env:Path = $env:Path + ';' + $BinDir }
Write-Host ("  comando criado: " + (Join-Path $BinDir 'vertt.cmd')) -ForegroundColor DarkGray

# ---------------------------------------------------------------- 4) setup
$env:PYTHONPATH = $InstallDir
if ($env:VERTT_NO_SETUP -ne '1') {
  Write-Host '  [4/4] configurando + testando as rotas do modelo na nuvem...' -ForegroundColor DarkGray
  Write-Host ''
  try {
    & $py -X utf8 -m vertt setup
  } catch {
    Write-Host ("  aviso: o setup retornou erro (" + $_.Exception.Message + "). Rode 'vertt setup' depois.") -ForegroundColor Yellow
  }
}

Write-Host ''
Write-Host '  VERTT SSOCIETY INSTALADO.' -ForegroundColor Red
Write-Host ''
Write-Host '  Abrir o localhost no navegador:    ' -NoNewline; Write-Host 'vertt open' -ForegroundColor Red
Write-Host '  Subir o servidor em primeiro plano: ' -NoNewline; Write-Host 'vertt up' -ForegroundColor Red
Write-Host '  Pergunta rapida no terminal:       ' -NoNewline; Write-Host 'vertt "sua pergunta"' -ForegroundColor Red
Write-Host '  Chat interativo no terminal:       ' -NoNewline; Write-Host 'vertt chat' -ForegroundColor Red
Write-Host '  Criar skill:                       ' -NoNewline; Write-Host 'vertt skill new "Minha Skill"' -ForegroundColor Red
Write-Host '  Testar as rotas do modelo:         ' -NoNewline; Write-Host 'vertt doctor --apply' -ForegroundColor Red
Write-Host ''
Write-Host '  Abra um terminal NOVO (para o PATH atualizar) antes de usar "vertt".' -ForegroundColor DarkGray
Write-Host '  Modelo pesado = nuvem. Config, skills e sessoes ficam em ~/.vertt' -ForegroundColor DarkGray
Write-Host ''
