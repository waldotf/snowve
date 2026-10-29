param(
    [Parameter(Mandatory = $true)][string]$SourceRoot
)
$ErrorActionPreference = 'Stop'
$sourceFile = Join-Path (Resolve-Path -LiteralPath $SourceRoot).Path 'CvGameCoreDLL_Expansion2\CvUnitMovement.cpp'
$outputRoot = Join-Path $PSScriptRoot 'local-prepared'
[void][IO.Directory]::CreateDirectory($outputRoot)
$encoding = [Text.Encoding]::GetEncoding(1252)
$original = [IO.File]::ReadAllText($sourceFile, $encoding)
if ($original.Contains('ParaguayMovementCost')) { throw 'Source already contains the Paraguay prototype.' }
$include = '#include "CvGameCoreUtils.h"'
$flat = 'return GC.getMOVE_DENOMINATOR();'
$normal = 'return std::max(1, std::min(iRegularCost, std::min(iRouteCost, iRouteFlatCost)));'
# Restrict replacements to the two public cost functions. Other helpers must stay intact.
$start = $original.IndexOf('int CvUnitMovement::MovementCost(')
$end = $original.IndexOf('bool CvUnitMovement::ConsumesAllMoves(', $start)
if ($start -lt 0 -or $end -lt 0) { throw 'Expected movement functions not found.' }
$body = $original.Substring($start, $end - $start)
if (($body.Split(@($flat), [StringSplitOptions]::None).Count - 1) -ne 2 -or
    ($body.Split(@($normal), [StringSplitOptions]::None).Count - 1) -ne 2) {
    throw 'Unexpected movement implementation; review before adapting.'
}
$body = $body.Replace($flat, 'return ParaguayMovementCost(pUnit, pFromPlot, pToPlot, GC.getMOVE_DENOMINATOR());')
$body = $body.Replace($normal, 'return ParaguayMovementCost(pUnit, pFromPlot, pToPlot, std::max(1, std::min(iRegularCost, std::min(iRouteCost, iRouteFlatCost))));')
$modified = $original.Substring(0, $start) + $body + $original.Substring($end)
if (($original.Split(@($include), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Unexpected include layout.' }
$helper = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'ParaguayMovement.inc')) -replace '\r?\n', "`r`n"
$modified = $modified.Replace($include, $include + "`r`n" + $helper)
[IO.File]::WriteAllText((Join-Path $outputRoot 'CvUnitMovement.original.cpp'), $original, $encoding)
[IO.File]::WriteAllText((Join-Path $outputRoot 'CvUnitMovement.cpp'), $modified, $encoding)
Write-Output "Prepared isolated source: $outputRoot\CvUnitMovement.cpp"
Write-Output 'Input source, active build, Lua and installed DLL are unchanged.'
