# Downloads the match archive for the lobby ratings into UI\StagingRoom\SkirmEloArchive.lua.
# Civilization V reads the file when it starts, and the lobby rates the matches (SkirmEloRatings.lua).
# Start it with UpdateRatings.cmd, then start or restart the game.
$ErrorActionPreference = 'Stop'

$Url = 'https://skirmstats.netlify.app/api/snapshots'
$Target = [IO.Path]::Combine($PSScriptRoot, 'UI', 'StagingRoom', 'SkirmEloArchive.lua')

try {
    # Older Windows versions do not offer TLS 1.2 by default.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $Client = New-Object Net.WebClient
    $Client.Headers.Add('User-Agent', 'MalrosSkirmRatings/1.0')
    $Bytes = $Client.DownloadData($Url)
} catch {
    Write-Host "Could not download the ratings: $($_.Exception.Message)"
    Write-Host 'The previous ratings stay in place.'
    exit 1
}

# Latin-1 maps each byte to one character, so the UTF-8 text is written back byte for byte.
$Latin1 = [Text.Encoding]::GetEncoding(28591)
$Json = $Latin1.GetString($Bytes)
if (-not $Json.TrimStart().StartsWith('{')) {
    Write-Host 'The archive sent an unexpected response. The previous ratings stay in place.'
    exit 1
}

# Lua long string: its closing bracket must not appear in the text. Lua 5.1 needs at least one '='.
$Level = '='
while ($Json.Contains(']' + $Level + ']')) {
    $Level += '='
}

$FetchedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm') + ' UTC'
$Lua = "-- Written by UpdateRatings.ps1. Run UpdateRatings.cmd in the mod folder again for newer ratings.`n" +
    "SkirmEloArchive = {`n" +
    "`tFetchedAt = `"$FetchedAt`",`n" +
    "`tJson = [" + $Level + "[" + $Json + "]" + $Level + "],`n" +
    "};`n"

# Write a temporary file first, so a failed write does not leave half a file behind.
$Temp = $Target + '.tmp'
[IO.File]::WriteAllText($Temp, $Lua, $Latin1)
[IO.File]::Copy($Temp, $Target, $true)
Remove-Item $Temp

Write-Host ("Saved the match archive ({0:N0} KB) to {1}" -f ($Bytes.Length / 1KB), $Target)
Write-Host 'Start or restart Civilization V to use the new ratings. Only the host of a lobby needs them.'
