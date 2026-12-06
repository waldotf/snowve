param([string]$NexusSource = "$PSScriptRoot\.toolchain\nexus-buddy")
$ErrorActionPreference = 'Stop'
$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319'
$project = Join-Path $NexusSource 'NexusBuddy\NexusBuddy.csproj'
$release = Join-Path $NexusSource 'NexusBuddy\bin\Release'
if (-not (Test-Path -LiteralPath $project)) { throw 'Clone Deliverator Nexus-Buddy-2 into .toolchain/nexus-buddy first. See README.' }
& (Join-Path $framework 'MSBuild.exe') $project /p:Configuration=Release /p:Platform=x86 /verbosity:quiet /nologo /p:WarningLevel=0
if ($LASTEXITCODE -ne 0) { throw 'Nexus Buddy build failed' }
$compilerArgs = @('/nologo','/platform:x86','/unsafe',"/out:$release\Gr2Convert.exe",
    "/r:$release\NexusBuddy2.exe", "/r:$release\Firaxis.Framework.dll",
    "/r:$release\Firaxis.Framework.Granny.dll", '/r:System.Windows.Forms.dll',
    "$PSScriptRoot\Gr2Convert.cs")
& (Join-Path $framework 'csc.exe') @compilerArgs
if ($LASTEXITCODE -ne 0) { throw 'Headless converter build failed' }
Copy-Item -LiteralPath "$release\NexusBuddy2.exe.config" -Destination "$release\Gr2Convert.exe.config"
Write-Output "Built $release\Gr2Convert.exe"
