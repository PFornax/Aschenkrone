# Here Comes the Horde - kleiner Prestige-Mod
# Gibt dem aktiven Spielstand (Slot 1) 10 Corrupted Hearts ("Prestige-Herzen").
# Der Spielstand bleibt erhalten: Stufe 30, Talente und alles andere bleiben unveraendert.
# Es werden nur moriana_hearts=10 und die Pruefsumme (FNV-1a 64) angepasst.

param(
    [int]$Slot = 1,
    [int]$Hearts = 10,
    [string]$SaveDir = (Join-Path $env:LOCALAPPDATA 'HereComesTheHorde')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Numerics

$defaultDir = Join-Path $env:LOCALAPPDATA 'HereComesTheHorde'

function Fail([string]$msg) {
    Write-Host ""
    Write-Host "FEHLER: $msg" -ForegroundColor Red
    exit 1
}

# --- Laufendes Spiel pruefen (nur beim echten Spielstand-Ordner) ---
if ([System.IO.Path]::GetFullPath($SaveDir).TrimEnd('\') -ieq [System.IO.Path]::GetFullPath($defaultDir).TrimEnd('\')) {
    foreach ($name in @('HereComesTheHorde', 'HereComesTheHorde-Dev')) {
        if (Get-Process -Name $name -ErrorAction SilentlyContinue) {
            Fail "Das Spiel laeuft noch ($name). Bitte schliesse das Spiel zuerst, sonst ueberschreibt es den Spielstand."
        }
    }
}

$profileName = if ($Slot -eq 1) { 'Campaign.ini' } else { "Campaign-$Slot.ini" }
$profilePath = Join-Path $SaveDir $profileName
$runPath = Join-Path $SaveDir 'CampaignRun.ini'

if (-not (Test-Path -LiteralPath $profilePath)) {
    Fail "Spielstand nicht gefunden: $profilePath"
}

# --- FNV-1a 64 Bit mit dem Offset, den das Spiel fuer die Pruefsumme nutzt ---
$mask = [System.Numerics.BigInteger]::Pow(2, 64) - 1
$prime = [System.Numerics.BigInteger]1099511628211
$offset = [System.Numerics.BigInteger]::Parse('14650FB0739D0383', [System.Globalization.NumberStyles]::HexNumber, [System.Globalization.CultureInfo]::InvariantCulture)

function Get-Fnv1a64([byte[]]$bytes) {
    $h = $offset
    foreach ($b in $bytes) {
        $h = ($h -bxor [int]$b)
        $h = ($h * $prime) -band $mask
    }
    return $h.ToString([System.Globalization.CultureInfo]::InvariantCulture)
}

# UTF-8 ohne BOM (die Save-Dateien sind reines ASCII/UTF-8 mit LF)
$utf8 = New-Object System.Text.UTF8Encoding($false)

# --- Sicherung anlegen (der Spielstand selbst bleibt erhalten) ---
$backupDir = Join-Path $SaveDir ("backups\slot$Slot-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
Copy-Item -LiteralPath $profilePath -Destination $backupDir
if (Test-Path -LiteralPath $runPath) { Copy-Item -LiteralPath $runPath -Destination $backupDir }
Write-Host "Sicherung: $backupDir"

$line = "moriana_hearts=$Hearts"

function Get-Newline([string]$text) {
    if ($text.Contains("`r`n")) { return "`r`n" }
    return "`n"
}

# --- 1) Campaign.ini: moriana_hearts setzen und Pruefsumme neu berechnen ---
$text = [System.IO.File]::ReadAllText($profilePath, [System.Text.Encoding]::UTF8)
$ckMatch = [regex]::Match($text, '(?m)^checksum=(\d+)[ \t]*\r?\n?$')
if (-not $ckMatch.Success) { Fail "Keine Pruefsumme in $profilePath gefunden." }
$body = $text.Substring(0, $ckMatch.Index)
$nl = Get-Newline $body

# Alte Zeile entfernen (falls der Mod schon einmal lief)
$body = [regex]::Replace($body, '(?m)^moriana_hearts=\d+[ \t]*\r?\n?', '')

# Passend zur Spiel-Reihenfolge direkt nach end_screen_shown= einfuegen
$anchor = [regex]::Match($body, '(?m)^end_screen_shown=[^\r\n]*(\r?\n|$)')
if ($anchor.Success) {
    $sep = if ($anchor.Groups[1].Length -gt 0) { $anchor.Groups[1].Value } else { $nl }
    $body = $body.Insert($anchor.Index + $anchor.Length, $line + $sep)
} else {
    $tal = [regex]::Match($body, '(?m)^talent\.')
    if ($tal.Success) {
        $body = $body.Insert($tal.Index, $line + $nl)
    } else {
        if ($body.Length -gt 0 -and -not $body.EndsWith("`n")) { $body += $nl }
        $body += $line + $nl
    }
}

$ck = Get-Fnv1a64 ([System.Text.Encoding]::UTF8.GetBytes($body))
$newText = $body + "checksum=$ck" + $nl
[System.IO.File]::WriteAllText($profilePath, $newText, $utf8)
Write-Host "OK: $profileName -> moriana_hearts=$Hearts (Pruefsumme $ck)"

# --- 2) CampaignRun.ini (falls vorhanden): [profile]-Schnappschuss mitziehen ---
if (Test-Path -LiteralPath $runPath) {
    $rtext = [System.IO.File]::ReadAllText($runPath, [System.Text.Encoding]::UTF8)
    $mProf = [regex]::Match($rtext, '(?m)^\[profile\]\r?\n')
    $mInt = [regex]::Match($rtext, '(?m)^\[integrity\]\r?\nchecksum=(\d+)')
    if (-not $mProf.Success -or -not $mInt.Success) {
        Fail "CampaignRun.ini hat ein unerwartetes Format."
    }
    $profStart = $mProf.Index + $mProf.Length
    $mEvents = [regex]::Match($rtext.Substring($profStart), '(?m)^\[events\]')
    if (-not $mEvents.Success) { Fail "CampaignRun.ini: [events] nicht gefunden." }
    $eventsIdx = $profStart + $mEvents.Index
    $seg = $rtext.Substring($profStart, $eventsIdx - $profStart)
    $rnl = Get-Newline $seg
    $seg = [regex]::Replace($seg, '(?m)^moriana_hearts=\d+[ \t]*\r?\n?', '')
    if ($seg.Length -gt 0 -and -not $seg.EndsWith("`n")) { $seg += $rnl }
    $seg += $line + $rnl
    $rtext2 = $rtext.Substring(0, $profStart) + $seg + $rtext.Substring($eventsIdx)

    # Pruefsumme ueber alles vor "[integrity]\nchecksum="
    $mInt2 = [regex]::Match($rtext2, '(?m)^\[integrity\]\r?\nchecksum=(\d+)')
    $prefix = $rtext2.Substring(0, $mInt2.Index)
    $suffix = $rtext2.Substring($mInt2.Index + $mInt2.Length)
    $head = $mInt2.Value.Substring(0, $mInt2.Value.Length - $mInt2.Groups[1].Length)
    $rck = Get-Fnv1a64 ([System.Text.Encoding]::UTF8.GetBytes($prefix))
    $rnew = $prefix + $head + $rck + $suffix
    [System.IO.File]::WriteAllText($runPath, $rnew, $utf8)
    Write-Host "OK: CampaignRun.ini -> [profile] moriana_hearts=$Hearts (Pruefsumme $rck)"
}

# --- Kontrolle: Dateien neu lesen und Pruefsummen nachrechnen ---
function Test-File([string]$path, [string]$pattern, [string]$label) {
    $t = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
    $m = [regex]::Match($t, $pattern)
    if (-not $m.Success) { Fail "Kontrolle fehlgeschlagen: $label (Pruefsumme nicht gefunden)" }
    $stored = $m.Groups[1].Value
    $calc = Get-Fnv1a64 ([System.Text.Encoding]::UTF8.GetBytes($t.Substring(0, $m.Index)))
    if ($stored -ne $calc) { Fail "Kontrolle fehlgeschlagen: $label (Pruefsumme stimmt nicht)" }
    if ($t -notmatch '(?m)^moriana_hearts=' + $Hearts + '\r?$') { Fail "Kontrolle fehlgeschlagen: $label (moriana_hearts fehlt)" }
    return $true
}

Test-File $profilePath '(?m)^checksum=(\d+)' $profileName | Out-Null
if (Test-Path -LiteralPath $runPath) {
    Test-File $runPath '(?m)^\[integrity\]\r?\nchecksum=(\d+)' 'CampaignRun.ini' | Out-Null
}

# --- Kurzer Bericht ---
$float = [regex]::Match($newText, '(?m)^moriana_hearts=(\d+)').Groups[1].Value
$lvl = [regex]::Match($newText, '(?m)^highest=(\d+)').Groups[1].Value
$sel = [regex]::Match($newText, '(?m)^selected=(\d+)').Groups[1].Value
Write-Host ""
Write-Host "Fertig. Spielstand Slot $Slot bleibt erhalten:" -ForegroundColor Green
Write-Host "  hoechste Stufe: $lvl, gewaehlte Stufe: $sel"
Write-Host "  Prestige-Herzen (moriana_hearts): $float"
Write-Host "  Talente und alles andere sind unveraendert."
Write-Host "Starte jetzt Here Comes the Horde. Die Herzen sind beim Oeffnen da."
Write-Host "(Rueckgaengig: Dateien aus dem Sicherungsordner zurueckkopieren.)"
