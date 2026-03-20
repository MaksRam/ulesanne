Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Failid
$eesnimedFile = Join-Path $PSScriptRoot "Eesnimed.txt"
$perenimedFile = Join-Path $PSScriptRoot "Perenimed.txt"
$kirjeldusedFile = Join-Path $PSScriptRoot "Kirjeldused.txt"

$eesnimed = Get-Content $eesnimedFile
$perenimed = Get-Content $perenimedFile
$kirjeldused = Get-Content $kirjeldusedFile

# Parooli funktsioon
function Parool {
    $length = Get-Random -Minimum 5 -Maximum 9

    $letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".ToCharArray()
    $first = Get-Random -InputObject $letters

    $chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".ToCharArray()
    $rest = -join (1..($length-1) | ForEach-Object { Get-Random -InputObject $chars })

    return "$first$rest"
}

# Remove diacritics function
# Source: https://stackoverflow.com/questions/7836670/how-remove-accents-in-powershell

function Remove-Diacritics {
    param ([String]$src = [String]::Empty)

    $normalized = $src.Normalize([Text.NormalizationForm]::FormD)
    $sb = New-Object Text.StringBuilder

    $normalized.ToCharArray() | ForEach-Object {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne [Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($_)
        }
    }

    return $sb.ToString()
}


$result = @()
$count = 5

# 👉 MUUDA SIIN:
$useSamePassword = $false

if ($useSamePassword) {
    $commonPassword = Parool
}

for ($i = 0; $i -lt $count; $i++) {

    $eesnimi = Get-Random $eesnimed
    $eesnimed = $eesnimed | Where-Object { $_ -ne $eesnimi }

    $perenimi = Get-Random $perenimed
    $perenimed = $perenimed | Where-Object { $_ -ne $perenimi }

    $kirjeldus = Get-Random $kirjeldused
    $kirjeldused = $kirjeldused | Where-Object { $_ -ne $kirjeldus }

    # Parool
    if ($useSamePassword) {
        $parool = $commonPassword
    } else {
        $parool = Parool
    }

    # Kasutajanimi tegemine
    $cleanEesnimi = $eesnimi -replace "[-\s]", ""
    $cleanPerenimi = $perenimi -replace "[-\s]", ""

    $cleanEesnimi = Remove-Diacritics $cleanEesnimi
    $cleanPerenimi = Remove-Diacritics $cleanPerenimi

    $kasutajanimi = ($cleanEesnimi + "." + $cleanPerenimi).ToLower()

    # Objekt
    $obj = [PSCustomObject]@{
        Eesnimi       = $eesnimi
        Perenimi      = $perenimi
        Kasutajanimi  = $kasutajanimi
        Parool        = $parool
        Kirjeldus     = $kirjeldus
    }

    $result += $obj
}

# CSV faili kirjutamine (ÜLEKIRJUTAMINE)
$outfile = Join-Path $PSScriptRoot "new_users_accounts.csv"

$result | Export-Csv -Path $outfile -Delimiter ";" -NoTypeInformation -Encoding UTF8

Write-Host "Fail loodud: $outfile"

$result | Format-Table