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

# ---- Nomes das atividades em ingles (nomes-en.tsv -> en/nomes-en.js) ----
# Chave normalizada igual a do navegador: minusculas, sem acentos, espacos simples.
function Normalizar([string]$s) {
    $d = $s.Normalize([Text.NormalizationForm]::FormD)
    $sb = New-Object Text.StringBuilder
    foreach ($ch in $d.ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch) -ne [Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($ch) }
    }
    return (($sb.ToString().ToLowerInvariant()) -replace '\s+', ' ').Trim()
}
$mapa = [ordered]@{}
$linhas = [IO.File]::ReadAllLines((Join-Path $raiz 'nomes-en.tsv'), $utf8) | Select-Object -Skip 1
foreach ($l in $linhas) {
    if (-not $l.Trim()) { continue }
    $c = $l -split "`t"
    if ($c.Count -ge 2 -and $c[1].Trim()) { $mapa[(Normalizar $c[0])] = $c[1].Trim() }
}
# Observacoes/motivos em ingles (obs-en.tsv). Um "-" na coluna de ingles esconde a observacao.
$obs = [ordered]@{}
foreach ($l in ([IO.File]::ReadAllLines((Join-Path $raiz 'obs-en.tsv'), $utf8) | Select-Object -Skip 1)) {
    if (-not $l.Trim()) { continue }
    $c = $l -split "`t"
    if ($c.Count -ge 2 -and $c[1].Trim()) { $obs[(Normalizar $c[0])] = $(if ($c[1].Trim() -eq '-') { '' } else { $c[1].Trim() }) }
}
$js = 'window.NOMES_EN = ' + ($mapa | ConvertTo-Json -Compress) + ";`n" + 'window.OBS_EN = ' + ($obs | ConvertTo-Json -Compress) + ";`n"
[IO.File]::WriteAllText((Join-Path $destDir 'nomes-en.js'), $js, $utf8)
Write-Host "OK: en/nomes-en.js gerado ($($mapa.Count) nomes, $($obs.Count) observacoes)"

# Avisa se alguma atividade da planilha ainda nao tem nome em ingles
$dadosTxt = [IO.File]::ReadAllText((Join-Path $raiz 'data.js'), $utf8) -replace '^window.DADOS = ', '' -replace ';\s*$', ''
$tarefas = ($dadosTxt | ConvertFrom-Json).tarefas
$faltando = $tarefas | ForEach-Object { $_.evento.Trim() } | Sort-Object -Unique | Where-Object { -not $mapa.Contains((Normalizar $_)) }
if ($faltando) {
    Write-Host "ATENCAO: $(@($faltando).Count) atividade(s) sem nome em ingles (adicione em nomes-en.tsv):" -ForegroundColor Yellow
    $faltando | ForEach-Object { Write-Host "  - $_" }
} else { Write-Host "OK: todas as atividades tem nome em ingles" }
$obsFalta = $tarefas | Where-Object { $_.obs } | ForEach-Object { $_.obs.Trim() } | Sort-Object -Unique | Where-Object { -not $obs.Contains((Normalizar $_)) }
if ($obsFalta) {
    Write-Host "ATENCAO: $(@($obsFalta).Count) observacao(oes) sem traducao (adicione em obs-en.tsv):" -ForegroundColor Yellow
    $obsFalta | ForEach-Object { Write-Host "  - $_" }
} else { Write-Host "OK: todas as observacoes tem traducao" }
