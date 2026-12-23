# Roda o Vertt SSociety direto do checkout, sem instalar.
#   .\run.ps1                 -> sobe o servidor localhost e abre o navegador (vertt open)
#   .\run.ps1 chat            -> chat interativo no terminal
#   .\run.ps1 ask "pergunta"  -> uma pergunta/tarefa so
#   .\run.ps1 doctor --apply  -> testa as rotas do modelo na nuvem
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$env:PYTHONPATH = $Root + $(if ($env:PYTHONPATH) { ';' + $env:PYTHONPATH } else { '' })

$py = $null
try {
  $p = & py -3 -c "import sys; print(sys.executable)" 2>$null
  if ($LASTEXITCODE -eq 0 -and $p) { $py = "$p".Trim() }
} catch {}
if (-not $py) {
  foreach ($n in 'python', 'python3') {
    $c = Get-Command $n -ErrorAction SilentlyContinue
    if ($c -and $c.Source) { $py = $c.Source; break }
  }
}
if (-not $py) { throw 'Python 3.9+ nao encontrado no PATH.' }

if ($args.Count -eq 0) {
  & $py -X utf8 -m vertt open
} else {
  & $py -X utf8 -m vertt @args
}
exit $LASTEXITCODE
