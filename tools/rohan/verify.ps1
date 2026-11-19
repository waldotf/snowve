$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/../.."

function Assert-That($Condition, [string]$Message) {
    if (!$Condition) { throw $Message }
}

$utf8 = [Text.UTF8Encoding]::new($false, $true)
[xml]$game = $utf8.GetString([IO.File]::ReadAllBytes("$PWD/Override/CIV5Units.xml"))
[xml]$locale = $utf8.GetString([IO.File]::ReadAllBytes("$PWD/Override/CIV5Units_Mongol.xml"))
Assert-That (!$game.SelectNodes('//Row//Row').Count -and !$locale.SelectNodes('//Row//Row').Count) 'Nested XML rows'

function Get-Row([string]$Table, [string]$Filter) {
    $rows = $game.SelectNodes("/GameData/$Table/Row[$Filter]")
    Assert-That ($rows.Count -eq 1) "Expected one row in $Table for $Filter"
    $rows[0]
}

function Assert-Fields($Row, [hashtable]$Fields) {
    foreach ($field in $Fields.Keys) {
        Assert-That ($Row.$field -ceq $Fields[$field]) "Unexpected $($Row.ParentNode.Name).$field for $($Row.OuterXml)"
    }
}

$civ = 'CIVILIZATION_MEC_ROHAN'
$leader = 'LEADER_MEC_THEODEN'
$trait = 'TRAIT_MEC_RIDERS_OF_ROHAN'
$unit = 'UNIT_MEC_ROHIRRIM'
$building = 'BUILDING_MEC_MEARAS_STABLE'
$promotion = 'PROMOTION_ROHAN_OPEN_TERRAIN'
$art = 'ART_DEF_UNIT_ROHAN_ROHIRRIM'
$member = 'ART_DEF_UNIT_MEMBER_ROHAN_ROHIRRIM'
$playerColor = 'PLAYERCOLOR_MEC_ROHAN'

$rohan = Get-Row 'Civilizations' "Type='$civ'"
$theoden = Get-Row 'Leaders' "Type='$leader'"
$rohirrim = Get-Row 'Units' "Type='$unit'"
$stable = Get-Row 'Buildings' "Type='$building'"
$riders = Get-Row 'UnitPromotions' "Type='$promotion'"

# Simulate SQLite's allocation in each table, including rows without an explicit ID.
$idReservations = @{
    Buildings = @{ $building = 691 }
    Civilizations = @{ $civ = 158 }
    Colors = @{ COLOR_PLAYER_MEC_ROHAN_ICON = 654; COLOR_PLAYER_MEC_ROHAN_BACKGROUND = 655 }
    Leaders = @{ $leader = 157 }
    PlayerColors = @{ $playerColor = 220 }
    Traits = @{ $trait = 168 }
    UnitPromotions = @{ $promotion = 381 }
    Units = @{ $unit = 335 }
}
foreach ($table in $idReservations.Keys) {
    $highest = 0
    $used = @{}
    foreach ($row in $game.SelectNodes("/GameData/$table/Row")) {
        $id = if ($null -eq $row.ID) { $highest + 1 } else { [int]$row.ID }
        Assert-That (!$used.ContainsKey($id)) "Duplicate allocated ID ${table}.$id"
        $used[$id] = [string]$row.Type
        $highest = [Math]::Max($highest, $id)
    }
    foreach ($type in $idReservations[$table].Keys) {
        $expected = $idReservations[$table][$type]
        $row = Get-Row $table "Type='$type'"
        Assert-Fields $row @{ ID = [string]$expected }
        Assert-That ($used[$expected] -ceq $type) "Unexpected owner of ID ${table}.$expected"
    }
}

$rohanRows = @($game.SelectNodes('/GameData/*/Row') | Where-Object {
    $_.OuterXml -match 'MEC_ROHAN|MEC_THEODEN|MEC_ROHIRRIM|MEC_MEARAS|MEC_RIDERS_OF_ROHAN|ROHAN_'
})
foreach ($row in $rohanRows) {
    $table = $row.ParentNode.Name
    $schema = $game.SelectSingleNode("/GameData/Table[@name='$table']")
    Assert-That ($schema -or $table.StartsWith('ArtDefine_') -or $table -in @('Diplomacy_Responses', 'IconTextureAtlases')) "Missing schema for $table"
    foreach ($field in $row.SelectNodes('*')) {
        $value = $field.InnerText
        if ($schema) {
            $column = $schema.SelectSingleNode("Column[@name='$($field.Name)']")
            Assert-That $column "Unknown column $table.$($field.Name)"
            $reference = $column.GetAttribute('reference')
            if ($value -and $reference -match '^([^(]+)\(([^)]+)\)$') {
                $target = $game.SelectSingleNode("/GameData/$($Matches[1])/Row[$($Matches[2])='$value']")
                Assert-That $target "Missing reference $value in $reference"
            }
        }
        if ($value -like 'TXT_KEY_*') {
            $key = $value -replace '%$', '1'
            $translations = $locale.SelectNodes("/GameData/Language_en_US/*[@Tag='$key']")
            Assert-That ($translations.Count -eq 1 -and $translations[0].Text) "Missing or duplicate text $key"
        }
    }
}

function Get-RowSignature($Row, [string[]]$Ignore) {
    ($Row.SelectNodes('*') | Where-Object { $_.Name -notin $Ignore } |
        Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.InnerText)" }) -join '|'
}

function Assert-InheritedRows([string]$Key, [string]$Baseline, [string]$Unique, [string]$ExtraYield) {
    $tables = $game.SelectNodes("/GameData/*[not(starts-with(name(), 'Civilization_')) and Row[$Key='$Baseline' or $Key='$Unique']]")
    foreach ($table in $tables) {
        $expected = @($table.SelectNodes("Row[$Key='$Baseline']") | ForEach-Object { Get-RowSignature $_ $Key })
        if ($table.Name -eq 'Building_ResourceYieldChanges' -and $ExtraYield) {
            $expected += $ExtraYield
        }
        $actual = @($table.SelectNodes("Row[$Key='$Unique']") | ForEach-Object { Get-RowSignature $_ $Key })
        $expectedRows = ($expected | Sort-Object) -join "`n"
        $actualRows = ($actual | Sort-Object) -join "`n"
        Assert-That ($expectedRows -ceq $actualRows) "Unexpected linked rows in $($table.Name) for $Unique"
    }
}

$knight = Get-Row 'Units' "Type='UNIT_KNIGHT'"
$baseStable = Get-Row 'Buildings' "Type='BUILDING_STABLE'"
$ignore = @('ID', 'Type', 'Description', 'Civilopedia', 'Strategy', 'Help', 'PortraitIndex', 'IconAtlas')
$unitIgnore = $ignore + @('Moves', 'UnitArtInfo', 'UnitFlagIconOffset', 'UnitFlagAtlas')
Assert-That ((Get-RowSignature $rohirrim $unitIgnore) -ceq (Get-RowSignature $knight $unitIgnore)) 'Rohirrim must inherit the Knight row'
Assert-That ((Get-RowSignature $stable $ignore) -ceq (Get-RowSignature $baseStable $ignore)) 'Mearas Stables must inherit the Stable row'
Assert-InheritedRows 'UnitType' 'UNIT_KNIGHT' $unit
Assert-InheritedRows 'BuildingType' 'BUILDING_STABLE' $building 'ResourceType=RESOURCE_HORSE|Yield=1|YieldType=YIELD_CULTURE'

Assert-Fields $rohirrim @{ Combat = '20'; Cost = '150'; Moves = '5'; Class = 'UNITCLASS_KNIGHT'; CombatClass = 'UNITCOMBAT_MOUNTED'; PrereqTech = 'TECH_CHIVALRY'; UnitArtInfo = $art }
Assert-Fields (Get-Row 'Unit_ClassUpgrades' "UnitType='$unit'") @{ UnitClassType = 'UNITCLASS_CAVALRY' }
Assert-Fields (Get-Row 'Unit_ResourceQuantityRequirements' "UnitType='$unit'") @{ ResourceType = 'RESOURCE_HORSE'; Cost = '1' }
Assert-Fields $stable @{ Cost = '100'; GoldMaintenance = '1'; PrereqTech = 'TECH_HORSEBACK_RIDING'; BuildingClass = 'BUILDINGCLASS_STABLE' }
Assert-Fields $riders @{ OpenAttack = '10'; OpenDefense = '10'; CannotBeChosen = 'true'; LostWithUpgrade = 'false' }
Assert-Fields (Get-Row 'Trait_FreePromotionUnitCombats' "TraitType='$trait'") @{ UnitCombatType = 'UNITCOMBAT_MOUNTED'; PromotionType = $promotion }
Assert-That (!$game.SelectNodes("/GameData/Trait_MovesChangeUnitCombats/Row[TraitType='$trait']").Count) 'Unexpected trait Movement bonus'
Assert-That (!$game.SelectNodes("/GameData/Unit_FreePromotions/Row[PromotionType='$promotion']").Count) 'The trait must be the source of the open-terrain promotion'

Assert-Fields (Get-Row 'Civilization_UnitClassOverrides' "CivilizationType='$civ'") @{ UnitClassType = 'UNITCLASS_KNIGHT'; UnitType = $unit }
Assert-Fields (Get-Row 'Civilization_BuildingClassOverrides' "CivilizationType='$civ'") @{ BuildingClassType = 'BUILDINGCLASS_STABLE'; BuildingType = $building }
Assert-Fields (Get-Row 'Civilization_Leaders' "CivilizationType='$civ'") @{ LeaderheadType = $leader }
Assert-Fields (Get-Row 'Leader_Traits' "LeaderType='$leader'") @{ TraitType = $trait }
Assert-Fields (Get-Row 'Civilization_FreeTechs' "CivilizationType='$civ'") @{ TechType = 'TECH_AGRICULTURE' }
Assert-Fields $rohan @{ SoundtrackTag = 'ENGLAND'; DefaultPlayerColor = $playerColor }

# Rohan's own art is in Mods/Rohan; the MEC atlases and map are shared with Gondor, Mordor and Isengard in Mods/LotR.
function Resolve-RohanFile([string]$Name) {
    foreach ($folder in @('Mods/Rohan', 'Mods/LotR', 'Mods/Lek Mod/Civilization Art/LotRRohan')) {
        if ($Name -and (Test-Path -LiteralPath "$folder/$Name" -PathType Leaf)) { return "$PWD/$folder/$Name" }
    }
    return $null
}
function Assert-RohanFile([string]$Name) {
    Assert-That ($null -ne (Resolve-RohanFile $Name)) "Missing Rohan asset $Name"
}

Assert-RohanFile $rohan.MapImage
Assert-RohanFile $rohan.DawnOfManImage
Assert-RohanFile $theoden.ArtDefineTag
[xml]$scene = [IO.File]::ReadAllText((Resolve-RohanFile $theoden.ArtDefineTag))
Assert-RohanFile $scene.LeaderScene.FallbackImage

$artInfo = Get-Row 'ArtDefine_UnitInfos' "Type='$art'"
Assert-Fields $artInfo @{ Formation = 'DefaultCavalry' }
Assert-Fields (Get-Row 'ArtDefine_UnitInfoMemberInfos' "UnitInfoType='$art'") @{ UnitMemberInfoType = $member }
$null = Get-Row 'ArtDefine_UnitMemberCombats' "UnitMemberType='$member'"
Assert-That ($game.SelectNodes("/GameData/ArtDefine_UnitMemberCombatWeapons/Row[UnitMemberType='$member']").Count -eq 2) 'Missing Rohirrim weapon art'
Assert-RohanFile (Get-Row 'ArtDefine_StrategicView' "StrategicViewType='$art'").Asset
$model = (Get-Row 'ArtDefine_UnitMemberInfos' "Type='$member'").Model
Assert-RohanFile $model
[xml]$fxs = [IO.File]::ReadAllText("$PWD/Mods/Rohan/$model")
Assert-RohanFile $fxs.Asset.Mesh.file
foreach ($texture in $fxs.Asset.Texture) {
    # Shared lighting textures are provided by the base game.
    if ($texture.file -notin @('Unit_Environment_Dull.dds', 'Unit_Environment_Sharp.dds', 'Unit_Irradiance.dds')) {
        Assert-RohanFile $texture.file
    }
}
Assert-That (@($fxs.Asset.Texture | Where-Object { $_.file -like 'Rohirrim_*.dds' }).Count -eq 2) 'Missing Rohirrim model textures'

$atlasSizes = @{
    LOTR_ICON_ATLAS = @(32, 45, 64, 80, 128, 214, 256)
    LOTR_ALPHA_ATLAS = @(16, 24, 32, 45, 48, 64, 80, 128, 214, 256)
    LOTR_MEC_UNIT_FLAG_ATLAS = @(32)
}
foreach ($atlas in $atlasSizes.Keys) {
    foreach ($size in $atlasSizes[$atlas]) {
        $entry = Get-Row 'IconTextureAtlases' "Atlas='$atlas' and IconSize='$size'"
        Assert-RohanFile $entry.Filename
        $dds = [IO.File]::ReadAllBytes((Resolve-RohanFile $entry.Filename))
        Assert-That ($dds.Length -ge 128 -and [Text.Encoding]::ASCII.GetString($dds, 0, 4) -ceq 'DDS ') "Invalid DDS header for $($entry.Filename)"
        $width = [BitConverter]::ToUInt32($dds, 16)
        $height = [BitConverter]::ToUInt32($dds, 12)
        Assert-That ($width -eq $size * [int]$entry.IconsPerRow -and $height -eq $size * [int]$entry.IconsPerColumn) "Atlas grid does not match $($entry.Filename)"
    }
}
foreach ($row in @($rohan, $rohirrim, $stable, $riders)) {
    Assert-Fields $row @{ IconAtlas = 'LOTR_ICON_ATLAS' }
}
# Théoden's portrait is the painted one in the shared LotR art atlas (cell 0).
Assert-Fields $theoden @{ IconAtlas = 'LOTR_ART_ATLAS'; PortraitIndex = '0' }
Assert-Fields $rohan @{ AlphaIconAtlas = 'LOTR_ALPHA_ATLAS'; PortraitIndex = '0' }
Assert-Fields $rohirrim @{ UnitFlagAtlas = 'LOTR_MEC_UNIT_FLAG_ATLAS' }

$tiers = [IO.File]::ReadAllText("$PWD/UI/StagingRoom/SkirmCivTiers.lua")
$memberships = @([regex]::Matches($tiers, '(?ms)^M\.([SABCDF])\s*=\s*\{([^}]+)\}') |
    Where-Object { $_.Groups[2].Value -cmatch '"Rohan"' })
Assert-That ($memberships.Count -eq 1 -and $memberships[0].Groups[1].Value -ceq 'D') 'Rohan must only appear in tier D'
Assert-That ($tiers.Contains('["Rohan"] = "CIVILIZATION_MEC_ROHAN"')) 'Missing Rohan in the lobby name map'

"PASS: $($rohanRows.Count) Rohan rows checked. IDs, gameplay, tier D, localization and packaged art verified."
