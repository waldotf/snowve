param([Parameter(Mandatory=$true)][string]$GamePath)
$ErrorActionPreference='Stop'
$nexusSource=Join-Path $PSScriptRoot '.toolchain\nexus-buddy'
if (-not (Test-Path -LiteralPath "$nexusSource\NexusBuddy\NexusBuddy.csproj")) {
    throw 'First clone the pinned Nexus Buddy repository documented in README.md.'
}
$dummy=Join-Path $PSScriptRoot '.toolchain\Dummy'
New-Item -ItemType Directory -Force -Path "$dummy\Assets","$dummy\Resource" | Out-Null
$regPath='HKCU:\Software\Firaxis\Tools'
$old=Get-ItemProperty -LiteralPath $regPath -Name ToolAssetPath -ErrorAction SilentlyContinue
$created=$false
try {
    if ($null -eq $old) {
        New-Item -Path $regPath -Force | Out-Null
        New-ItemProperty -LiteralPath $regPath -Name ToolAssetPath -Value $dummy -PropertyType String | Out-Null
        $created=$true
    }
    & python "$PSScriptRoot\extract_wonder_template.py" $GamePath
    if ($LASTEXITCODE -ne 0) { throw 'Template extraction failed' }
    & python "$PSScriptRoot\make_ground_decals.py"
    if ($LASTEXITCODE -ne 0) { throw 'Ground decals failed' }
    & python "$PSScriptRoot\export_br2.py"
    if ($LASTEXITCODE -ne 0) { throw 'BR2 export failed' }
    & "$PSScriptRoot\build_converter.ps1" -NexusSource $nexusSource
    $output=Join-Path $PSScriptRoot ('.toolchain\runs\'+[Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $output -Force | Out-Null
    $converter=Join-Path $nexusSource 'NexusBuddy\bin\Release\Gr2Convert.exe'
    $template=Join-Path $PSScriptRoot '.toolchain\vanilla\halicarnassus.gr2'
    foreach ($name in @('nine_garrisons','althing','huey_teocalli','tintagel_castle','via_appia')) {
        & $converter --landmark-wonder $template "$PSScriptRoot\.toolchain\br2\$name.br2" "$PSScriptRoot\.toolchain\br2\${name}_hb.br2" $name "$output\Skirm_${name}.gr2"
        if ($LASTEXITCODE -ne 0) { throw "GR2 conversion failed: $name" }
    }
    & python "$PSScriptRoot\package_wonders.py" --converted $output
    if ($LASTEXITCODE -ne 0) { throw 'Packaging failed' }
    & python "$PSScriptRoot\verify_game_assets.py" --native
    if ($LASTEXITCODE -ne 0) { throw 'Native asset validation failed' }
} finally {
    if ($created) {
        $current=Get-ItemProperty -LiteralPath $regPath -Name ToolAssetPath -ErrorAction SilentlyContinue
        if ($current.ToolAssetPath -eq $dummy) {
            Remove-ItemProperty -LiteralPath $regPath -Name ToolAssetPath
        }
    }
}
