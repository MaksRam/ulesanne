Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# -----------------------------
# Kontroll, et skript on admin
# -----------------------------
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Skript peab olema käivitatud administraatorina!" -ForegroundColor Red
    exit
}

# -----------------------------
# Failide teed
# -----------------------------
$inputFile = Join-Path $PSScriptRoot "new_users_accounts.csv"
$existsFile = Join-Path $PSScriptRoot "accounts_exists.csv"

if (!(Test-Path $inputFile)) {
    Write-Host "Fail puudub: $inputFile"
    exit
}

$users = Import-Csv -Path $inputFile -Delimiter ";"

# -----------------------------
# Funktsioon diakriitikate eemaldamiseks
# Source: https://stackoverflow.com/questions/7836670/how-remove-accents-in-powershell
# Answer: https://stackoverflow.com/a/7840951
# Author: vonPryz, License: CC BY-SA 3.0, Retrieved: 2026-03-19
# -----------------------------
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

# -----------------------------
# Menüu
# -----------------------------
Write-Host "Vali tegevus:"
Write-Host "1 - Lisa kasutajad"
Write-Host "2 - Kustuta kasutaja"
$choice = Read-Host "Sisesta valik (1/2)"

# -----------------------------
# 1️⃣ Lisamine
# -----------------------------
if ($choice -eq "1") {

    $existingAccounts = @()

    foreach ($user in $users) {

        $username = $user.Kasutajanimi
        $password = $user.Parool
        $fullname = "$($user.Eesnimi) $($user.Perenimi)"
        $description = $user.Kirjeldus.Substring(0, [Math]::Min(48, $user.Kirjeldus.Length))

        # Kontroll kas kasutaja juba eksisteerib
        net user $username 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Kasutaja juba olemas: $username" -ForegroundColor Yellow
            $existingAccounts += [PSCustomObject]@{Kasutajanimi=$username}
            continue
        }

        # Kasutaja loomine
        net user $username $password /add
        if ($LASTEXITCODE -ne 0) {
            Write-Host "VIGA! Ei saanud luua kasutajat: $username" -ForegroundColor Red
            continue
        }

        # Täisnimi
        net user $username /fullname:"$fullname"
        # Kirjeldus
        net user $username /comment:"$description"
        # Parooli muutmine esimesel logimisel
        net user $username /logonpasswordchg:yes

        Write-Host "Kasutaja loodud: $username" -ForegroundColor Green
    }

    # Salvesta olemasolevad kasutajad CSV-sse
    if ($existingAccounts.Count -gt 0) {
        $existingAccounts | Export-Csv -Path $existsFile -Delimiter ";" -NoTypeInformation -Encoding UTF8
        Write-Host "Olemasolevad kasutajad salvestatud faili: $existsFile"
    }
}

# -----------------------------
# 2️⃣ Kustutamine
# -----------------------------
elseif ($choice -eq "2") {

    # Näita ainult sinu lisatud kasutajaid
    $usernames = $users.Kasutajanimi

    Write-Host "Vali kasutaja kustutamiseks:"
    for ($i = 0; $i -lt $usernames.Count; $i++) {
        Write-Host "$i - $($usernames[$i])"
    }

    $index = Read-Host "Sisesta number"

    if ($index -match '^\d+$' -and $index -lt $usernames.Count) {

        $selectedUser = $usernames[$index]

        net user $selectedUser 2>$null
        if ($LASTEXITCODE -eq 0) {
            net user $selectedUser /delete
            Write-Host "Kasutaja kustutatud: $selectedUser" -ForegroundColor Green
        } else {
            Write-Host "Kasutajat ei leitud: $selectedUser" -ForegroundColor Yellow
        }

    } else {
        Write-Host "Vale valik"
    }
}

else {
    Write-Host "Vale valik"
}