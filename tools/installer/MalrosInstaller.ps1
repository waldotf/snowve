# Malros Mod Installer. Start it with "Install Malros Mod.cmd" next to this file.
# Lists the releases of the GitLab project (publish.py creates one for every build; its zip and info.json are in the
# package registry), downloads the chosen build, moves older copies of the package out of Assets\DLC, installs the new
# folder, copies the Defiance Map Pack from its Maps folder to Assets\Maps unless the same maps are there already (older
# copies of the map scripts go to a backup), clears the game cache and downloads the lobby ratings (UpdateRatings.ps1).
# Windows PowerShell 5.1 (Windows 10 and 11) with Windows Forms. Keep this file ASCII: PowerShell 5.1 reads scripts
# without a byte order mark as ANSI.
$ErrorActionPreference = 'Stop'

$InstallerVersion = '1.2'
$ProjectApi = 'https://gitlab.com/api/v4/projects/87808505'
$ModPackage = 'malros-mod'
# The GUID in MPModsPack.Civ5Pkg. Every Malros build has it, so two of them in Assets\DLC would clash.
$PackageGuid = '{b5932ae4-0f4f-498f-9333-e2d31b20e095}'
$CivFolderName = "Sid Meier's Civilization V"
$SteamAppId = 8930
# Next to Assets, on the same drive as the game, so moving folders into Assets\DLC is a rename. The names are about as
# long as "Assets\DLC", so the longest file paths stay the same length.
$StagingName = 'MalrosTmp'
$BackupName = 'MalrosBackup'
$MaxPath = 259
# The game's folder in Documents: cache, and Maps for the player's own map scripts. Older copies of the build's map
# scripts go to MalrosMapsBackup next to Maps, where the game does not look.
$CivUserFolder = Join-Path ([Environment]::GetFolderPath('MyDocuments')) "My Games\Sid Meier's Civilization 5"
$MapsFolder = Join-Path $CivUserFolder 'Maps'
$MapsBackupFolder = Join-Path $CivUserFolder 'MalrosMapsBackup'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.Windows.Forms.Application]::EnableVisualStyles()
# Older Windows versions do not offer TLS 1.2 by default.
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$script:Versions = @()
$script:Job = $null
$script:Client = $null
$script:Busy = $false
$script:Downloading = $false
$script:InstalledVersion = ''
$LogFile = Join-Path ([IO.Path]::GetTempPath()) 'MalrosInstaller.log'
# The Civilization V folder picked last time.
$SettingsFile = Join-Path $env:APPDATA 'MalrosInstaller.txt'

$ColorGood = [System.Drawing.Color]::FromArgb(0, 110, 40)
$ColorBad = [System.Drawing.Color]::FromArgb(180, 20, 20)
$ColorHint = [System.Drawing.Color]::FromArgb(70, 70, 70)

# ---------------------------------------------------------------------------------------------------------------------
# Finding the game

function Get-SteamRoots {
    $roots = @()
    foreach ($key in @('HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')) {
        try {
            $item = Get-ItemProperty -Path $key -ErrorAction Stop
            foreach ($name in @('SteamPath', 'InstallPath')) {
                if ($item.PSObject.Properties[$name] -and $item.$name) {
                    $roots += ($item.$name -replace '/', '\')
                }
            }
        } catch { }
    }
    $roots += 'C:\Program Files (x86)\Steam'
    $roots += 'C:\Program Files\Steam'
    return $roots | Select-Object -Unique
}

function Get-SteamLibraries {
    $libraries = @()
    foreach ($root in Get-SteamRoots) {
        $libraries += $root
        # Path.Combine, not Join-Path: Join-Path fails for a drive that no longer exists (an unplugged library).
        $vdf = [IO.Path]::Combine($root, 'steamapps\libraryfolders.vdf')
        if (Test-Path -LiteralPath $vdf) {
            $text = [IO.File]::ReadAllText($vdf)
            # New format: "path" "D:\\SteamLibrary"; old format: "1" "D:\\SteamLibrary".
            foreach ($m in [regex]::Matches($text, '"(?:path|\d+)"\s+"([^"]+)"')) {
                $libraries += ($m.Groups[1].Value -replace '\\\\', '\')
            }
        }
    }
    return $libraries | Select-Object -Unique
}

function Test-CivFolder([string]$Path) {
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Container)) { return $false }
    $hasExe = $false
    foreach ($exe in @('CivilizationV.exe', 'CivilizationV_DX11.exe', 'CivilizationV_Tablet.exe')) {
        if (Test-Path -LiteralPath (Join-Path $Path $exe)) { $hasExe = $true }
    }
    return $hasExe -and (Test-Path -LiteralPath (Join-Path $Path 'Assets\DLC') -PathType Container)
}

function Find-CivFolder {
    $candidates = @()
    foreach ($key in @("HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Steam App $SteamAppId",
                       "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App $SteamAppId")) {
        try {
            $item = Get-ItemProperty -Path $key -ErrorAction Stop
            if ($item.PSObject.Properties['InstallLocation'] -and $item.InstallLocation) { $candidates += $item.InstallLocation }
        } catch { }
    }
    foreach ($library in Get-SteamLibraries) {
        $candidates += [IO.Path]::Combine($library, "steamapps\common\$CivFolderName")
    }
    foreach ($candidate in $candidates) {
        if (Test-CivFolder $candidate) { return $candidate.TrimEnd('\') }
    }
    return $null
}

# Every folder in Assets\DLC with a Civ5Pkg file. Malros builds have its GUID; other mod packs such as LEKMOD use the
# same file name, MPModsPack.Civ5Pkg, with another GUID. The game's own DLC folders have other file names.
function Get-DlcPackages([string]$CivPath) {
    $result = @()
    $dlc = Join-Path $CivPath 'Assets\DLC'
    foreach ($dir in Get-ChildItem -LiteralPath $dlc -Directory -ErrorAction SilentlyContinue) {
        foreach ($pkg in Get-ChildItem -LiteralPath $dir.FullName -Filter '*.Civ5Pkg' -File -ErrorAction SilentlyContinue) {
            $guid = ''
            $name = ''
            try {
                $text = [IO.File]::ReadAllText($pkg.FullName)
                $g = [regex]::Match($text, '<GUID>\s*([^<]+?)\s*</GUID>')
                if ($g.Success) { $guid = $g.Groups[1].Value }
                $n = [regex]::Match($text, '<Name>\s*<Value[^>]*>\s*([^<]+?)\s*</Value>')
                if ($n.Success) { $name = $n.Groups[1].Value }
            } catch { }
            $result += [pscustomobject]@{
                Folder      = $dir.Name
                Path        = $dir.FullName
                Guid        = $guid
                PackageName = $name
                IsMalros    = ($guid -eq $PackageGuid)
                IsModPack   = ($pkg.Name -eq 'MPModsPack.Civ5Pkg')
            }
        }
    }
    return $result
}

# "MP ModsPack - Malros 8.5.3-B3.7.2" in the Civ5Pkg, or the folder name "Malros Mod 8.5.3-B3.7.2".
function Get-PackageVersion($Package) {
    $m = [regex]::Match([string]$Package.PackageName, 'Malros\s+(\S+)\s*$')
    if ($m.Success) { return $m.Groups[1].Value }
    $m = [regex]::Match([string]$Package.Folder, '^Malros Mod\s+(\S+)$')
    if ($m.Success) { return $m.Groups[1].Value }
    return ''
}

function Start-Game {
    Write-Log 'Starting Civilization V...'
    try {
        Start-Process "steam://rungameid/$SteamAppId"
        return
    } catch {
        Write-Log ('Could not start the game through Steam: ' + $_.Exception.Message)
    }
    $civ = $PathBox.Text.Trim().TrimEnd('\')
    foreach ($exe in @('Launcher.exe', 'CivilizationV.exe')) {
        $path = Join-Path $civ $exe
        if (Test-Path -LiteralPath $path) {
            try { Start-Process -FilePath $path -WorkingDirectory $civ; return } catch { }
        }
    }
    [System.Windows.Forms.MessageBox]::Show($Form, 'Could not start Civilization V. Start it from Steam.', 'Malros Mod Installer', 'OK', 'Information') | Out-Null
}

# ---------------------------------------------------------------------------------------------------------------------
# Maps. The Defiance Map Pack comes with the build, in its Maps folder, and is copied to Assets\Maps like a downloaded
# map pack (the game does not list map scripts from a DLC folder). In multiplayer the game finds a map script by its
# path, so every player needs the pack in the same folder: Assets\Maps\<folder name in the build>. A copy there with
# the same map scripts as the build stays as it is. Every other copy, in Assets\Maps or Documents\...\Maps, goes to
# MalrosMapsBackup next to Documents\...\Maps, whatever its version: the scripts include each other by file name, so
# the game could load it instead.

function Remove-EmptyFolders([string]$Dir, [string]$Root) {
    while ($Dir -and $Dir.Length -gt $Root.Length -and $Dir.StartsWith($Root, [StringComparison]::OrdinalIgnoreCase) -and
           (Test-Path -LiteralPath $Dir) -and -not (Get-ChildItem -LiteralPath $Dir -Force | Select-Object -First 1)) {
        Remove-Item -LiteralPath $Dir -Force
        $Dir = Split-Path -Parent $Dir
    }
}

# A map script's text without carriage returns, so a copy that only differs in line endings counts as the same.
function Get-MapScriptText([string]$Path) {
    return [IO.File]::ReadAllText($Path).Replace("`r", '')
}

# Moves a file to the map backup, keeping its path below the map folder it was in.
function Move-ToMapsBackup([string]$File, $Pack) {
    $backupFile = Join-Path (Join-Path $MapsBackupFolder $Pack.Label) $File.Substring($Pack.Root.Length).TrimStart('\')
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($backupFile)) | Out-Null
    # File.Move also works across drives.
    [IO.File]::Move($File, $backupFile)
    Remove-EmptyFolders ([IO.Path]::GetDirectoryName($File)) $Pack.Root
}

# Installs the build's map packs where needed. Returns the folders with the current maps, whether they were there
# already, and how many old map files went to the backup.
function Update-MapPacks([string]$BuildMaps, [string]$Civ) {
    $build = @{}
    foreach ($f in Get-ChildItem -LiteralPath $BuildMaps -Recurse -File -Filter '*.lua') { $build[$f.Name] = Get-MapScriptText $f.FullName }
    $result = [pscustomobject]@{ Folders = @(); Kept = $false; Moved = 0 }
    if ($build.Count -eq 0) { return $result }

    # Every copy of the build's map scripts, grouped by map pack: the folder right below Maps (such as
    # "Defiance Map Pack v2.0.1"), or Maps itself for loose files.
    $packs = [ordered]@{}
    $roots = @(
        @{ Path = (Join-Path $Civ 'Assets\Maps'); Label = 'Game Assets Maps' },
        @{ Path = $MapsFolder; Label = 'Documents Maps' }
    )
    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root.Path -PathType Container)) { continue }
        $full = [IO.Path]::GetFullPath($root.Path).TrimEnd('\')
        foreach ($f in Get-ChildItem -LiteralPath $full -Recurse -File -Filter '*.lua' -ErrorAction SilentlyContinue) {
            if (-not $build.ContainsKey($f.Name)) { continue }
            $relative = $f.FullName.Substring($full.Length).TrimStart('\')
            $top = $relative.Split('\')[0]
            $dir = $full
            if ($top -ne $relative) { $dir = Join-Path $full $top }
            if (-not $packs.Contains($dir)) { $packs[$dir] = [pscustomobject]@{ Dir = $dir; Root = $full; Label = $root.Label; Files = @() } }
            $packs[$dir].Files += $f.FullName
        }
    }

    # Where the build's packs belong.
    $targets = @{}
    foreach ($d in Get-ChildItem -LiteralPath $BuildMaps -Directory) {
        $targets[[IO.Path]::GetFullPath((Join-Path $Civ ('Assets\Maps\' + $d.Name))).TrimEnd('\').ToLowerInvariant()] = $d
    }

    # A pack is current if it is in its folder and has each of the build's map scripts once, with the same text.
    $current = @()
    $old = @()
    foreach ($pack in $packs.Values) {
        $same = $targets.ContainsKey($pack.Dir.ToLowerInvariant()) -and $pack.Files.Count -eq $build.Count
        if ($same) {
            $seen = @{}
            foreach ($file in $pack.Files) {
                $name = [IO.Path]::GetFileName($file)
                if ($seen.ContainsKey($name) -or (Get-MapScriptText $file) -ne $build[$name]) { $same = $false; break }
                $seen[$name] = $true
            }
        }
        if ($same) {
            $current += $pack
            Write-Log ('The current Defiance maps are already in {0}; left as they are.' -f $pack.Dir)
        } else {
            $old += $pack
        }
    }

    if ($old.Count -gt 0) {
        # Only the latest backup is kept.
        Remove-FolderQuietly $MapsBackupFolder
        foreach ($pack in $old) {
            foreach ($file in $pack.Files) {
                Move-ToMapsBackup $file $pack
                Write-Log ('Moved the old map file {0} to the backup' -f $file)
                $result.Moved++
            }
            # A pack folder left with only its readme goes to the backup as well, so it does not look like an empty
            # map pack.
            if ($pack.Dir -ne $pack.Root -and (Test-Path -LiteralPath $pack.Dir -PathType Container)) {
                $rest = @(Get-ChildItem -LiteralPath $pack.Dir -Recurse -File -Force)
                if (-not ($rest | Where-Object { $_.Extension -notin @('.txt', '.md', '.url') })) {
                    foreach ($f in $rest) { Move-ToMapsBackup $f.FullName $pack }
                    Remove-EmptyFolders $pack.Dir $pack.Root
                    Write-Log ('Moved the rest of the old map pack {0} to the backup' -f $pack.Dir)
                }
            }
        }
    }

    $result.Folders = @($current | ForEach-Object { $_.Dir })
    $result.Kept = $current.Count -gt 0
    $kept = @($current | ForEach-Object { $_.Dir.ToLowerInvariant() })

    # The build's other packs go to Assets\Maps, the way a player installs a downloaded map pack.
    foreach ($key in @($targets.Keys)) {
        if ($kept -contains $key) { continue }
        $d = $targets[$key]
        $target = Join-Path $Civ ('Assets\Maps\' + $d.Name)
        Remove-FolderQuietly $target
        $source = $d.FullName.TrimEnd('\')
        $count = 0
        foreach ($f in Get-ChildItem -LiteralPath $source -Recurse -File) {
            $file = Join-Path $target $f.FullName.Substring($source.Length).TrimStart('\')
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file)) | Out-Null
            [IO.File]::Copy($f.FullName, $file, $true)
            $count++
        }
        Write-Log ('Installed {0} map files to {1}' -f $count, $target)
        $result.Folders += $target
    }
    return $result
}

# ---------------------------------------------------------------------------------------------------------------------
# Window state

function Write-Log([string]$Text) {
    $line = (Get-Date).ToString('HH:mm:ss') + '  ' + $Text
    $LogBox.AppendText($line + "`r`n")
    try { Add-Content -LiteralPath $LogFile -Value $line } catch { }
}

function Format-Size($Bytes) {
    return ('{0:N0} MB' -f ([double]$Bytes / 1MB))
}

function Pump { [System.Windows.Forms.Application]::DoEvents() }

function Set-Status([string]$Text, $Color = $null) {
    $StatusLabel.Text = $Text
    if ($Color) { $StatusLabel.ForeColor = $Color } else { $StatusLabel.ForeColor = $ColorHint }
}

function Set-Details([bool]$Show) {
    $LogBox.Visible = $Show
    if ($Show) {
        $Form.ClientSize = New-Object System.Drawing.Size(640, 766)
        $DetailsLink.Text = 'Hide details'
    } else {
        $Form.ClientSize = New-Object System.Drawing.Size(640, 608)
        $DetailsLink.Text = 'Show details'
    }
}

function Get-SelectedBuild {
    $i = $VersionCombo.SelectedIndex
    if ($i -lt 0 -or $i -ge $script:Versions.Count) { return $null }
    return $script:Versions[$i]
}

function Set-Busy([bool]$Busy) {
    $script:Busy = $Busy
    foreach ($c in @($PathBox, $BrowseButton, $VersionCombo, $RefreshButton, $CacheCheck, $RatingsCheck, $InstallButton, $PlayButton)) {
        $c.Enabled = -not $Busy
    }
    $CancelButton.Visible = $Busy
    $CancelButton.Enabled = $Busy
    if ($Busy) {
        $Form.Cursor = [System.Windows.Forms.Cursors]::AppStarting
    } else {
        $Form.Cursor = [System.Windows.Forms.Cursors]::Default
        Update-Status
    }
}

# The folder line, the install button's text and the hint below the button, from the folder and the selected build.
function Update-Status {
    if ($script:Busy) { return }
    $path = $PathBox.Text.Trim().TrimEnd('\')
    $civOk = Test-CivFolder $path
    $malros = @()
    $script:InstalledVersion = ''
    if (-not $civOk) {
        $FolderLabel.Text = 'Civilization V was not found in this folder. Click Browse... and pick the folder that holds CivilizationV.exe.'
        $FolderLabel.ForeColor = $ColorBad
    } else {
        $malros = @(Get-DlcPackages $path | Where-Object { $_.IsMalros })
        if ($malros.Count -eq 0) {
            $FolderLabel.Text = 'Civilization V found. The Malros Mod is not installed yet.'
        } else {
            $script:InstalledVersion = Get-PackageVersion $malros[0]
            $FolderLabel.Text = 'Civilization V found. Installed: ' + (($malros | ForEach-Object { $_.Folder }) -join ', ')
        }
        $FolderLabel.ForeColor = $ColorGood
    }

    $v = Get-SelectedBuild
    $PlayButton.Enabled = $civOk -and $malros.Count -gt 0

    if (-not $civOk) {
        $InstallButton.Text = 'Install'
        $InstallButton.Enabled = $false
        Set-Status 'Step 1: pick the Civilization V folder.' $ColorBad
        return
    }
    if (-not $v) {
        $InstallButton.Text = 'Install'
        $InstallButton.Enabled = $false
        if ($script:Versions.Count -eq 0) { Set-Status 'No builds listed. Check your internet connection and click Refresh.' $ColorBad }
        else { Set-Status 'Step 2: pick a build.' }
        return
    }
    $InstallButton.Enabled = $true
    $installed = $script:InstalledVersion
    $selected = [string]$v.version
    if (-not $installed) {
        $InstallButton.Text = 'Install ' + $selected
        Set-Status 'Ready to install.'
    } elseif ($installed -eq $selected) {
        $InstallButton.Text = 'Reinstall ' + $selected
        Set-Status ('{0} is installed already. Reinstalling repairs a damaged installation.' -f $selected) $ColorGood
    } else {
        # The list is newest first.
        $installedIndex = -1
        for ($i = 0; $i -lt $script:Versions.Count; $i++) { if ([string]$script:Versions[$i].version -eq $installed) { $installedIndex = $i } }
        if ($installedIndex -ge 0 -and $installedIndex -lt $VersionCombo.SelectedIndex) {
            $InstallButton.Text = 'Install ' + $selected
            Set-Status ('Note: {0} is older than the installed {1}.' -f $selected, $installed) $ColorBad
        } else {
            $InstallButton.Text = 'Update to ' + $selected
            Set-Status ('Updates {0} to {1}.' -f $installed, $selected)
        }
    }
}

function Update-Notes {
    $v = Get-SelectedBuild
    if (-not $v) { return }
    $notes = ''
    if ($v.PSObject.Properties['notes'] -and $v.notes) { $notes = [string]$v.notes }
    $NotesBox.Text = ($notes -replace "`r?`n", "`r`n")
}

function Get-PackageUrl([string]$Package, [string]$Version, [string]$File) {
    return '{0}/packages/generic/{1}/{2}/{3}' -f $ProjectApi, $Package, [Uri]::EscapeDataString($Version), [Uri]::EscapeDataString($File)
}

function Get-Json([string]$Url) {
    $client = New-Object Net.WebClient
    $client.Headers.Add('User-Agent', "MalrosInstaller/$InstallerVersion")
    $client.Encoding = [Text.Encoding]::UTF8
    return ($client.DownloadString($Url) | ConvertFrom-Json)
}

function Load-Index {
    $VersionCombo.Items.Clear()
    $script:Versions = @()
    $NotesBox.Text = 'Getting the list of builds...'
    $UpdateLink.Visible = $false
    Set-Status 'Getting the list of builds...'
    $Form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    Pump
    Write-Log 'Getting the list of builds...'
    try {
        # Newest first. A deleted release takes its build out of the list.
        $releases = Get-Json "$ProjectApi/releases?per_page=100"
    } catch {
        Write-Log ('Could not get the list of builds: ' + $_.Exception.Message)
        $NotesBox.Text = "Could not get the list of builds from GitLab:`r`n" + $_.Exception.Message + "`r`n`r`nCheck your internet connection and click Refresh."
        $Form.Cursor = [System.Windows.Forms.Cursors]::Default
        Update-Status
        return
    }
    $versions = @()
    $installer = $null
    foreach ($r in $releases) {
        $tag = [string]$r.tag_name
        $links = @()
        if ($r.PSObject.Properties['assets'] -and $r.assets.links) { $links = @($r.assets.links) }
        # The newest release's installer link, e.g. .../packages/generic/malros-installer/1.0/Malros-Mod-Installer.zip.
        foreach ($l in $links) {
            $m = [regex]::Match([string]$l.url, '/malros-installer/([^/]+)/')
            if ($m.Success -and -not $installer) { $installer = @{ Version = [Uri]::UnescapeDataString($m.Groups[1].Value); Url = [string]$l.url } }
        }
        if (-not ($links | Where-Object { ([string]$_.url) -match '/malros-mod/' })) { continue }
        try {
            $info = Get-Json (Get-PackageUrl $ModPackage $tag 'info.json')
        } catch {
            Write-Log ('Skipped release {0}: no info.json ({1})' -f $tag, $_.Exception.Message)
            continue
        }
        $info | Add-Member -NotePropertyName url -NotePropertyValue (Get-PackageUrl $ModPackage $tag ([string]$info.file)) -Force
        # The release text, which can be edited in GitLab after publishing.
        if ($r.PSObject.Properties['description'] -and $r.description) {
            $info | Add-Member -NotePropertyName notes -NotePropertyValue ([string]$r.description) -Force
        }
        $versions += $info
    }
    $script:Versions = $versions
    $NotesBox.Text = ''
    for ($i = 0; $i -lt $script:Versions.Count; $i++) {
        $v = $script:Versions[$i]
        $text = '{0}     {1}, {2}' -f $v.version, $v.date, (Format-Size $v.size)
        if ($i -eq 0) { $text += '     (newest)' }
        $VersionCombo.Items.Add($text) | Out-Null
    }
    Write-Log ('{0} build(s) available.' -f $script:Versions.Count)
    $Form.Cursor = [System.Windows.Forms.Cursors]::Default
    if ($VersionCombo.Items.Count -gt 0) { $VersionCombo.SelectedIndex = 0 } else { Update-Status }
    if ($installer) {
        $isNewer = $false
        try { $isNewer = ([version]$installer.Version -gt [version]$InstallerVersion) } catch { }
        if ($isNewer) {
            $UpdateLink.Text = ('A newer installer (version {0}) is available. Click here to download it.' -f $installer.Version)
            $UpdateLink.Tag = $installer.Url
            $UpdateLink.Visible = $true
        }
    }
}

# ---------------------------------------------------------------------------------------------------------------------
# Installing. The download runs asynchronously (WebClient events arrive on the window's thread); the rest runs in
# steps that let the window repaint.

function Fail([string]$Text) {
    Write-Log ('ERROR: ' + $Text)
    $script:Downloading = $false
    $Progress.Value = 0
    Set-Busy $false
    Set-Status 'Not installed. See the details below.' $ColorBad
    Set-Details $true
    [System.Windows.Forms.MessageBox]::Show($Form, $Text, 'Malros Mod Installer', 'OK', 'Error') | Out-Null
}

function Remove-FolderQuietly([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        try { Remove-Item -LiteralPath $Path -Recurse -Force } catch { Write-Log ("Could not delete {0}: {1}" -f $Path, $_.Exception.Message) }
    }
}

function Start-Install {
    $civ = $PathBox.Text.Trim().TrimEnd('\')
    if (-not (Test-CivFolder $civ)) {
        Fail 'This is not a Civilization V folder. Pick the folder that holds CivilizationV.exe and the Assets folder.'
        return
    }
    $v = Get-SelectedBuild
    if (-not $v) {
        Fail 'No build selected. Click Refresh to get the list of builds.'
        return
    }

    while (@(Get-Process -Name 'CivilizationV*' -ErrorAction SilentlyContinue).Count -gt 0) {
        $answer = [System.Windows.Forms.MessageBox]::Show($Form, "Civilization V is still running.`r`n`r`nClose the game, then click Retry.",
            'Malros Mod Installer', 'RetryCancel', 'Warning')
        if ($answer -ne 'Retry') { return }
    }

    $dlc = Join-Path $civ 'Assets\DLC'
    $staging = Join-Path $civ $StagingName
    $backup = Join-Path $civ $BackupName
    $packages = @(Get-DlcPackages $civ)
    $malros = @($packages | Where-Object { $_.IsMalros })
    $others = @($packages | Where-Object { -not $_.IsMalros -and $_.IsModPack -and $_.Folder -ne $v.folder })
    $sameName = @($packages | Where-Object { -not $_.IsMalros -and $_.Folder -eq $v.folder })
    if ($sameName.Count -gt 0) {
        Fail ("Assets\DLC already has a folder named '{0}' that is not a Malros Mod build. Move it away first." -f $v.folder)
        return
    }

    # Longest path once installed: the index stores the longest path inside the mod's folder, top folder included.
    if ($v.PSObject.Properties['longest_path'] -and $v.longest_path) {
        $longest = [Math]::Max($dlc.Length, $staging.Length) + 1 + [int]$v.longest_path
        if ($longest -gt $MaxPath) {
            $answer = [System.Windows.Forms.MessageBox]::Show($Form,
                ("Some file paths would be {0} characters long; Windows allows {1}. The game would then miss files.`r`n`r`nInstall the game in a folder with a shorter path, or continue anyway?" -f $longest, $MaxPath),
                'Malros Mod Installer', 'YesNo', 'Warning')
            if ($answer -ne 'Yes') { return }
        }
    }

    $drive = $null
    try { $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($civ)) } catch { }
    if ($drive -and $drive.AvailableFreeSpace -lt (4 * [double]$v.size)) {
        $answer = [System.Windows.Forms.MessageBox]::Show($Form,
            ("Only {0} free on drive {1}. The download and the unpacked mod need about {2}. Continue anyway?" -f (Format-Size $drive.AvailableFreeSpace), $drive.Name, (Format-Size (4 * [double]$v.size))),
            'Malros Mod Installer', 'YesNo', 'Warning')
        if ($answer -ne 'Yes') { return }
    }

    $text = "Install Malros Mod {0}?`r`n`r`nThe mod goes to:`r`n  {1}" -f $v.version, $dlc
    if ($malros.Count -gt 0) {
        $text += "`r`n`r`nThe installed build is moved to the backup folder {0} next to Assets (the game does not load it there; an older backup is deleted):`r`n  {1}" -f $BackupName, (($malros | ForEach-Object { $_.Folder }) -join "`r`n  ")
    }
    if ($others.Count -gt 0) {
        $text += "`r`n`r`nOther mod packs in Assets\DLC stay where they are. The game loads them together with this mod, which usually does not work:`r`n  {0}" -f (($others | ForEach-Object { $_.Folder + '  (' + $_.PackageName + ')' }) -join "`r`n  ")
    }
    $answer = [System.Windows.Forms.MessageBox]::Show($Form, $text, 'Malros Mod Installer', 'OKCancel', 'Question')
    if ($answer -ne 'OK') { return }

    Set-Busy $true
    $LogBox.Clear()
    Write-Log ("Installing Malros Mod {0} into {1}" -f $v.version, $dlc)
    try { [IO.File]::WriteAllText($SettingsFile, $civ) } catch { }
    Remove-FolderQuietly $staging
    try { New-Item -ItemType Directory -Path $staging -Force | Out-Null } catch { Fail ("Could not create {0}: {1}" -f $staging, $_.Exception.Message); return }

    $zip = Join-Path $staging ([string]$v.file)
    $script:Job = @{ Version = $v; Civ = $civ; Dlc = $dlc; Staging = $staging; Backup = $backup; Zip = $zip; Malros = $malros }

    Write-Log ("Downloading {0} ({1})..." -f $v.file, (Format-Size $v.size))
    Set-Status 'Downloading...'
    $script:Client = New-Object Net.WebClient
    $script:Client.Headers.Add('User-Agent', "MalrosInstaller/$InstallerVersion")
    $script:Client.add_DownloadProgressChanged({
        param($s, $e)
        $Progress.Value = [Math]::Min(70, [int]($e.ProgressPercentage * 0.7))
        Set-Status ('Downloading: {0} of {1}' -f (Format-Size $e.BytesReceived), (Format-Size $script:Job.Version.size))
    })
    $script:Client.add_DownloadFileCompleted({
        param($s, $e)
        $script:Downloading = $false
        $CancelButton.Enabled = $false
        if ($e.Cancelled) { Stop-Install; return }
        if ($e.Error) { Fail ('The download failed: ' + $e.Error.Message + "`r`n`r`nCheck your internet connection and try again."); return }
        Complete-Install
    })
    $script:Downloading = $true
    $script:Client.DownloadFileAsync([Uri][string]$v.url, $zip)
}

function Stop-Install {
    Write-Log 'Download cancelled. Nothing was changed.'
    Remove-FolderQuietly $script:Job.Staging
    $Progress.Value = 0
    Set-Busy $false
    Set-Status 'Cancelled. Nothing was changed.'
}

function Complete-Install {
    $job = $script:Job
    $v = $job.Version
    try {
        Set-Status 'Checking the download...'
        Pump
        $length = (Get-Item -LiteralPath $job.Zip).Length
        if ($length -ne [long]$v.size) { Fail ("The download has {0} bytes instead of {1}. Try again." -f $length, $v.size); return }
        $hash = (Get-FileHash -LiteralPath $job.Zip -Algorithm SHA256).Hash
        if ($hash -ne ([string]$v.sha256).ToUpperInvariant()) { Fail 'The download is damaged (checksum does not match). Try again.'; return }
        Write-Log 'Download complete and checked.'

        # Unpack entry by entry, so the progress bar moves and the window stays responsive.
        Set-Status 'Unpacking...'
        $root = [IO.Path]::GetFullPath($job.Staging) + '\'
        $archive = [IO.Compression.ZipFile]::OpenRead($job.Zip)
        try {
            $entries = $archive.Entries
            $count = $entries.Count
            $n = 0
            foreach ($entry in $entries) {
                $target = [IO.Path]::GetFullPath((Join-Path $job.Staging ($entry.FullName -replace '/', '\')))
                if (-not $target.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { throw ('Unexpected path in the zip: ' + $entry.FullName) }
                if ($entry.FullName.EndsWith('/')) {
                    [IO.Directory]::CreateDirectory($target) | Out-Null
                } else {
                    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
                }
                $n++
                if ($n % 40 -eq 0) {
                    $Progress.Value = 70 + [int](18 * $n / $count)
                    Set-Status ('Unpacking: {0} of {1} files' -f $n, $count)
                    Pump
                }
            }
        } finally {
            $archive.Dispose()
        }
        $unpacked = Join-Path $job.Staging ([string]$v.folder)
        if (-not (Test-Path -LiteralPath (Join-Path $unpacked 'MPModsPack.Civ5Pkg'))) { Fail ("The zip has no folder '{0}' with MPModsPack.Civ5Pkg." -f $v.folder); return }
        Write-Log ('Unpacked {0} files.' -f $count)
        Remove-Item -LiteralPath $job.Zip -Force

        # Older builds out of Assets\DLC. Only the latest backup is kept.
        $Progress.Value = 90
        if ($job.Malros.Count -gt 0) {
            Set-Status 'Moving the old build to the backup...'
            Pump
            Remove-FolderQuietly $job.Backup
            New-Item -ItemType Directory -Path $job.Backup -Force | Out-Null
            foreach ($old in $job.Malros) {
                [IO.Directory]::Move($old.Path, (Join-Path $job.Backup $old.Folder))
                Write-Log ("Moved {0} to {1}" -f $old.Folder, $job.Backup)
            }
        }

        $installed = Join-Path $job.Dlc ([string]$v.folder)
        [IO.Directory]::Move($unpacked, $installed)
        Write-Log ('Installed to ' + $installed)

        Remove-FolderQuietly $job.Staging

        # The map pack comes with the build (its Maps folder) and goes to Assets\Maps, unless it is there already in its
        # folder; other copies there or in Documents would clash with it.
        $Progress.Value = 92
        $buildMaps = Join-Path $installed 'Maps'
        $movedMaps = 0
        $mapsTarget = $null
        $mapsKept = $false
        $mapsProblem = $false
        if (Test-Path -LiteralPath $buildMaps -PathType Container) {
            Set-Status 'Checking the Defiance maps...'
            Pump
            try {
                $maps = Update-MapPacks $buildMaps $job.Civ
                $movedMaps = $maps.Moved
                $mapsKept = $maps.Kept
                if ($maps.Folders.Count -gt 0) { $mapsTarget = $maps.Folders -join "`r`n  " }
            } catch {
                $mapsProblem = $true
                Write-Log ('Could not install the maps: ' + $_.Exception.Message)
            }
        }

        $Progress.Value = 95
        if ($CacheCheck.Checked) {
            $cache = Join-Path $CivUserFolder 'cache'
            if (Test-Path -LiteralPath $cache) {
                Set-Status 'Clearing the game cache...'
                Pump
                foreach ($item in Get-ChildItem -LiteralPath $cache -Force) {
                    try { Remove-Item -LiteralPath $item.FullName -Recurse -Force } catch { Write-Log ("Could not delete {0}: {1}" -f $item.FullName, $_.Exception.Message) }
                }
                Write-Log ('Cleared the game cache: ' + $cache)
            } else {
                Write-Log ('No game cache found at ' + $cache)
            }
        }

        $Progress.Value = 97
        if ($RatingsCheck.Checked) {
            $ratings = Join-Path $installed 'UpdateRatings.ps1'
            if (Test-Path -LiteralPath $ratings) {
                Set-Status 'Downloading the lobby ratings...'
                Pump
                $powershell = Join-Path $PSHOME 'powershell.exe'
                $output = & $powershell -NoProfile -ExecutionPolicy Bypass -File $ratings 2>&1
                foreach ($line in $output) { if ([string]$line) { Write-Log ([string]$line) } }
            }
        }

        $Progress.Value = 100
        Write-Log ("Malros Mod {0} is installed." -f $v.version)
        Set-Busy $false
        $done = "Malros Mod {0} is installed." -f $v.version
        if ($mapsTarget) { $done = "Malros Mod {0} and the Defiance maps are installed." -f $v.version }
        Set-Status $done $ColorGood
        $message = $done + "`r`n`r`nEveryone in a game needs the same build."
        if ($mapsTarget -and $mapsKept) {
            $message += "`r`n`r`nThe current Defiance maps were already installed and were left as they are:`r`n  {0}" -f $mapsTarget
        } elseif ($mapsTarget) {
            $message += "`r`n`r`nThe Defiance maps are in:`r`n  {0}" -f $mapsTarget
        }
        if ($movedMaps -gt 0) {
            $message += "`r`n`r`n{0} files of other copies of the Defiance maps were moved to:`r`n  {1}" -f $movedMaps, $MapsBackupFolder
        }
        if ($mapsProblem) {
            $message += "`r`n`r`nThe Defiance maps could not be installed; see the details. Copy the folders in the build's Maps folder to Assets\Maps by hand and remove older copies of the map pack."
            Set-Details $true
        }
        $answer = [System.Windows.Forms.MessageBox]::Show($Form, $message + "`r`n`r`nStart Civilization V now?", 'Malros Mod Installer', 'YesNo', 'Information')
        if ($answer -eq 'Yes') { Start-Game }
    } catch {
        Fail ('Installation failed: ' + $_.Exception.Message)
    }
}

# ---------------------------------------------------------------------------------------------------------------------
# Layout

$Form = New-Object System.Windows.Forms.Form
$Form.Text = "Malros Mod Installer $InstallerVersion"
$Form.StartPosition = 'CenterScreen'
$Form.FormBorderStyle = 'FixedSingle'
$Form.MaximizeBox = $false
$Form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

function New-Control([string]$Type, $Parent, [int]$X, [int]$Y, [int]$W, [int]$H, [string]$Text = '') {
    $c = New-Object ('System.Windows.Forms.' + $Type)
    $c.Location = New-Object System.Drawing.Point($X, $Y)
    $c.Size = New-Object System.Drawing.Size($W, $H)
    if ($Text) { $c.Text = $Text }
    $Parent.Controls.Add($c)
    return $c
}

$Header = New-Control 'Panel' $Form 0 0 640 64
$Header.BackColor = [System.Drawing.Color]::White
$Title = New-Control 'Label' $Header 16 8 600 30 'Malros Mod Installer'
$Title.Font = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
$Subtitle = New-Control 'Label' $Header 18 38 600 20 'Installs the Malros Mod and the Defiance maps for Civilization V. Close the game first.'
$Subtitle.ForeColor = $ColorHint

$FolderGroup = New-Control 'GroupBox' $Form 12 74 616 92 '1. Civilization V folder'
$PathBox = New-Control 'TextBox' $FolderGroup 12 24 486 24
$BrowseButton = New-Control 'Button' $FolderGroup 506 22 98 27 'Browse...'
$FolderLabel = New-Control 'Label' $FolderGroup 12 54 592 34

$BuildGroup = New-Control 'GroupBox' $Form 12 174 616 224 '2. Build'
$VersionCombo = New-Control 'ComboBox' $BuildGroup 12 24 486 24
$VersionCombo.DropDownStyle = 'DropDownList'
$RefreshButton = New-Control 'Button' $BuildGroup 506 22 98 27 'Refresh'
$NotesBox = New-Control 'TextBox' $BuildGroup 12 56 592 156
$NotesBox.Multiline = $true
$NotesBox.ReadOnly = $true
$NotesBox.ScrollBars = 'Vertical'
$NotesBox.BackColor = [System.Drawing.SystemColors]::Window

$OptionsGroup = New-Control 'GroupBox' $Form 12 406 616 74 '3. Options'
$CacheCheck = New-Control 'CheckBox' $OptionsGroup 12 22 592 22 'Clear the game cache (recommended after every update)'
$CacheCheck.Checked = $true
$RatingsCheck = New-Control 'CheckBox' $OptionsGroup 12 46 592 22 'Download the lobby ratings (only the host needs them)'
$RatingsCheck.Checked = $true

$InstallButton = New-Control 'Button' $Form 12 490 236 40 'Install'
$InstallButton.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$CancelButton = New-Control 'Button' $Form 256 490 100 40 'Cancel'
$CancelButton.Visible = $false
$PlayButton = New-Control 'Button' $Form 460 490 168 40 'Start Civilization V'

$StatusLabel = New-Control 'Label' $Form 12 538 616 20
$Progress = New-Control 'ProgressBar' $Form 12 560 616 16
$Progress.Maximum = 100

$UpdateLink = New-Control 'LinkLabel' $Form 12 584 500 20
$UpdateLink.Visible = $false
$DetailsLink = New-Control 'LinkLabel' $Form 528 584 100 20 'Show details'
$DetailsLink.TextAlign = 'TopRight'

$LogBox = New-Control 'TextBox' $Form 12 610 616 146
$LogBox.Multiline = $true
$LogBox.ReadOnly = $true
$LogBox.ScrollBars = 'Vertical'
$LogBox.BackColor = [System.Drawing.SystemColors]::Window
Set-Details $false

$BrowseButton.add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Pick the Civilization V folder (it holds CivilizationV.exe and the Assets folder).'
    if (Test-Path -LiteralPath $PathBox.Text) { $dialog.SelectedPath = $PathBox.Text }
    if ($dialog.ShowDialog($Form) -eq 'OK') { $PathBox.Text = $dialog.SelectedPath }
})
$PathBox.add_TextChanged({ Update-Status })
$RefreshButton.add_Click({ try { Load-Index } catch { Fail ('Could not read the list of builds: ' + $_.Exception.Message) } })
$VersionCombo.add_SelectedIndexChanged({ Update-Notes; Update-Status })
$InstallButton.add_Click({ try { Start-Install } catch { Fail ('Installation failed: ' + $_.Exception.Message) } })
$CancelButton.add_Click({
    if ($script:Downloading -and $script:Client) {
        $CancelButton.Enabled = $false
        Set-Status 'Cancelling...'
        $script:Client.CancelAsync()
    }
})
$PlayButton.add_Click({ Start-Game })
$UpdateLink.add_LinkClicked({ if ($UpdateLink.Tag) { Start-Process ([string]$UpdateLink.Tag) } })
$DetailsLink.add_LinkClicked({ Set-Details (-not $LogBox.Visible) })
$Form.add_FormClosing({
    param($s, $e)
    if ($script:Busy -and $script:Job) {
        $answer = [System.Windows.Forms.MessageBox]::Show($Form, 'The installation is still running. Close anyway?', 'Malros Mod Installer', 'YesNo', 'Warning')
        if ($answer -ne 'Yes') { $e.Cancel = $true; return }
        if ($script:Client) { $script:Client.CancelAsync() }
    }
})
$Form.add_Shown({
    Write-Log "Malros Mod Installer $InstallerVersion (log: $LogFile)"
    $found = $null
    try {
        if (Test-Path -LiteralPath $SettingsFile) {
            $saved = ([IO.File]::ReadAllText($SettingsFile)).Trim()
            if (Test-CivFolder $saved) { $found = $saved }
        }
    } catch { }
    if (-not $found) { $found = Find-CivFolder }
    if ($found) {
        $PathBox.Text = $found
        Write-Log ('Found Civilization V: ' + $found)
    } else {
        $PathBox.Text = "C:\Program Files (x86)\Steam\steamapps\common\$CivFolderName"
        Write-Log 'Civilization V was not found automatically. Pick its folder with Browse...'
    }
    Update-Status
    Pump
    try { Load-Index } catch { Write-Log ('Could not read the list of builds: ' + $_.Exception.Message) }
})

try {
    [System.Windows.Forms.Application]::Run($Form)
} catch {
    [System.Windows.Forms.MessageBox]::Show(('The installer stopped with an error: ' + $_.Exception.Message), 'Malros Mod Installer', 'OK', 'Error') | Out-Null
}
