# Gera a versao em ingles (en/index.html) a partir da versao em portugues (index.html).
# A versao em portugues NAO e alterada. Rode sempre que mudar o index.html:
#   .\gerar-ingles.ps1
# As traducoes ficam em traducoes-en.json (pares [texto em portugues, texto em ingles]).
$ErrorActionPreference = 'Stop'
$raiz = $PSScriptRoot
$utf8 = New-Object Text.UTF8Encoding $false
$html = [IO.File]::ReadAllText((Join-Path $raiz 'index.html'), $utf8)
$pares = [IO.File]::ReadAllText((Join-Path $raiz 'traducoes-en.json'), $utf8) | ConvertFrom-Json
$falhas = @()
foreach ($p in $pares) {
    $de = [string]$p[0]; $para = [string]$p[1]
    if ($html.IndexOf($de, [StringComparison]::Ordinal) -lt 0) { $falhas += $de; continue }
    $html = $html.Replace($de, $para)
}
if ($falhas.Count) {
    Write-Host "ATENCAO: $($falhas.Count) trecho(s) nao encontrado(s) no index.html:" -ForegroundColor Yellow
    $falhas | ForEach-Object { Write-Host ('  - ' + $_.Substring(0, [Math]::Min(110, $_.Length))) }
}
$destDir = Join-Path $raiz 'en'
if (-not (Test-Path $destDir)) { New-Item -ItemType Directory $destDir | Out-Null }
[IO.File]::WriteAllText((Join-Path $destDir 'index.html'), $html, $utf8)
Write-Host "OK: en/index.html gerado ($($pares.Count) traducoes, $($falhas.Count) falha(s))"
