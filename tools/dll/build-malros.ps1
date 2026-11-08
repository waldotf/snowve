param(
    [Parameter(Mandatory = $true)][string]$SourceRoot,
    [string]$VisualStudioRoot = 'C:\Program Files (x86)\Microsoft Visual Studio 9.0',
    [string[]]$AdditionalSources = @()
)
$ErrorActionPreference = 'Stop'
$SourceRoot = (Resolve-Path -LiteralPath $SourceRoot).Path
$projectRoot = Join-Path $SourceRoot 'CvGameCoreDLL_Expansion2'
$legacyPath = Join-Path $projectRoot 'CvGameCoreDLL_Expansion2.vcproj'
$modernPath = Join-Path $projectRoot 'CvGameCoreDLL_Expansion2.vs2013.vcxproj'
$builder = Join-Path $VisualStudioRoot 'VC\vcpackages\vcbuild.exe'
if (-not (Test-Path -LiteralPath $builder)) { throw "VC2008 builder missing: $builder" }

# Generate a separate project; preserve the supplied projects and all C++ files.
[xml]$legacy = Get-Content -LiteralPath $legacyPath
[xml]$modern = Get-Content -LiteralPath $modernPath
$paths = @($legacy.SelectNodes('//File') | ForEach-Object { $_.RelativePath -replace '^\.\\', '' })
$added = @()
$compileInputs = @($modern.Project.ItemGroup.ClCompile | Where-Object Include | ForEach-Object { $_.Include }) + $AdditionalSources
foreach ($inputPath in ($compileInputs | Select-Object -Unique)) {
    if ($inputPath -and $inputPath -notin $paths) {
        if (-not (Test-Path -LiteralPath (Join-Path $projectRoot $inputPath))) {
            throw "Source file missing: $inputPath"
        }
        $node = $legacy.CreateElement('File')
        $node.SetAttribute('RelativePath', '.\' + $inputPath)
        [void]$legacy.VisualStudioProject.Files.AppendChild($node)
        $added += $inputPath
    }
}
$generatedProject = Join-Path $projectRoot 'ReplayBuild.vcproj'
$legacy.Save($generatedProject)
$solutionPath = Join-Path $SourceRoot 'ReplayBuild.vs2008.sln'
$solution = @'
Microsoft Visual Studio Solution File, Format Version 10.00
# Visual Studio 2008
Project("{8BC9CEB8-8B4A-11D0-8D11-00A0C91BC942}") = "CvGameCoreDLL_Expansion2", "CvGameCoreDLL_Expansion2\ReplayBuild.vcproj", "{F58F230D-EE4A-40E0-91D5-93626E790055}"
EndProject
Global
    GlobalSection(SolutionConfigurationPlatforms) = preSolution
        Mod|Win32 = Mod|Win32
    EndGlobalSection
    GlobalSection(ProjectConfigurationPlatforms) = postSolution
        {F58F230D-EE4A-40E0-91D5-93626E790055}.Mod|Win32.ActiveCfg = Mod|Win32
        {F58F230D-EE4A-40E0-91D5-93626E790055}.Mod|Win32.Build.0 = Mod|Win32
    EndGlobalSection
EndGlobal
'@
[IO.File]::WriteAllText($solutionPath, ($solution -replace '\r?\n', "`r`n") + "`r`n", [Text.Encoding]::ASCII)
$env:VS90COMNTOOLS = Join-Path $VisualStudioRoot 'Common7\Tools\'
$logPath = Join-Path $SourceRoot 'replay-build.log'
Write-Output "Added build inputs: $($added -join ', ')"
& $builder $solutionPath 'Mod|Win32' /nologo /nocolor "/logfile:$logPath"
if ($LASTEXITCODE -ne 0) { throw "DLL build failed ($LASTEXITCODE). See $logPath" }
$dllPath = Join-Path $SourceRoot 'BuildOutput\VS2008_ModWin32\CvGameCore_Expansion2.dll'
if (-not (Test-Path -LiteralPath $dllPath)) { throw "Expected DLL missing: $dllPath" }
Get-FileHash -LiteralPath $dllPath -Algorithm SHA256
Write-Output 'Build only: no game installation files were replaced.'
