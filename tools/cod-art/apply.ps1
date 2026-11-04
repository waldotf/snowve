$ErrorActionPreference='Stop'
$root=[IO.Path]::GetFullPath("$PSScriptRoot/../..")
$path=Join-Path $root 'Override/CIV5Units.xml'
$utf8=New-Object Text.UTF8Encoding($false)
$data=[IO.File]::ReadAllText($path)
$eol=if($data.Contains("`r`n")){"`r`n"}else{"`n"}
function Set-Row($type,$fields) {
    $pattern='(?s)<Row>\s*<Type>'+[regex]::Escape($type)+'</Type>.*?</Row>'
    $matches=[regex]::Matches($script:data,$pattern)
    if($matches.Count -ne 1) { throw "Expected one row: $type" }
    $old=$matches[0].Value; $new=$old
    foreach($key in $fields.Keys) {
        if([regex]::Matches($new,"<$key>.*?</$key>").Count -ne 1) { throw "Missing unique $key in $type" }
        $new=[regex]::Replace($new,"<$key>.*?</$key>","<$key>$($fields[$key])</$key>")
    }
    $script:data=$script:data.Replace($old,$new)
}
Set-Row CIVILIZATION_COD @{PortraitIndex=0;IconAtlas='COD_COLOR_ATLAS';AlphaIconAtlas='COD_ALPHA_ATLAS';DawnOfManImage='CodDawn.dds'}
Set-Row LEADER_COD_PRICE @{PortraitIndex=1;IconAtlas='COD_COLOR_ATLAS';ArtDefineTag='CodPrice_Scene.xml'}
Set-Row UNIT_COD_NO_SCOPER @{PortraitIndex=2;IconAtlas='COD_COLOR_ATLAS'}
Set-Row BUILDING_COD_LOBBY @{PortraitIndex=3;IconAtlas='COD_COLOR_ATLAS'}
Set-Row BUILDING_COD_KILLSTREAK @{PortraitIndex=5;IconAtlas='COD_COLOR_ATLAS'}
Set-Row PROMOTION_COD_TACTICAL_INSERTION @{PortraitIndex=4;IconAtlas='COD_COLOR_ATLAS'}
Set-Row PROMOTION_COD_NO_SCOPE @{PortraitIndex=2;IconAtlas='COD_COLOR_ATLAS'}
if(-not $data.Contains('<Atlas>COD_COLOR_ATLAS</Atlas>')) {
    $rows="`t`t<!-- Call of Duty artwork: tools/cod-art/README.md -->`r`n"
    foreach($size in @(256,128,80,64,48,45,32,24,22,16)) {
        foreach($kind in @('COLOR','ALPHA')) {
            $file=if($kind -eq 'COLOR'){"CodAtlas$size.dds"}else{"CodAlpha$size.dds"}
            $cols=if($kind -eq 'COLOR'){4}else{1};$lines=if($kind -eq 'COLOR'){2}else{1}
            $rows+="`t`t<Row>`r`n`t`t`t<Atlas>COD_$($kind)_ATLAS</Atlas>`r`n`t`t`t<IconSize>$size</IconSize>`r`n`t`t`t<Filename>$file</Filename>`r`n`t`t`t<IconsPerRow>$cols</IconsPerRow>`r`n`t`t`t<IconsPerColumn>$lines</IconsPerColumn>`r`n`t`t</Row>`r`n"
        }
    }
    if(([regex]::Matches($data,'</IconTextureAtlases>')).Count -ne 1){throw 'Atlas table not unique'}
    $rows=$rows.Replace("`r`n",$eol)
    $data=$data.Replace('</IconTextureAtlases>',$rows+'</IconTextureAtlases>')
}
$null=[xml]$data
[IO.File]::WriteAllText($path,$data,$utf8)
