# Malros Mod Installer. Start it with "Install Malros Mod.cmd" next to this file.
# Lists the releases of the GitLab project (publish.py creates one for every build; its zip and info.json are in the
# package registry), downloads the chosen build, moves older copies of the package out of Assets\DLC, installs the new folder, clears the game cache and downloads the lobby ratings (UpdateRatings.ps1).
# Windows PowerShell 5.1 (Windows 10 and 11) with Windows Forms. Keep this file ASCII: PowerShell 5.1 reads scripts
# without a byte order mark as ANSI.
$ErrorActionPreference = 'Stop'

$InstallerVersion = '1.1'
$ProjectApi = 'https://gitlab.com/api/v4/projects/87808505'
$ModPackage = 'malros-mod'
# The GUID in MPModsPack.Civ5Pkg. Every Malros build has it, so two of them in Assets\DLC would clash.
$PackageGuid = '{b5932ae4-0f4f-498f-9333-e2d31b20e095}'
$CivFolderName = "Sid Meier's Civilization V"
# Next to Assets, on the same drive as the game, so moving folders into Assets\DLC is a rename. The names are about as
# long as "Assets\DLC", so the longest file paths stay the same length.
$StagingName = 'MalrosTmp'
$BackupName = 'MalrosBackup'
$MaxPath = 259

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
$LogFile = Join-Path ([IO.Path]::GetTempPath()) 'MalrosInstaller.log'
# The Civilization V folder picked last time.
$SettingsFile = Join-Path $env:APPDATA 'MalrosInstaller.txt'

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
    foreach ($key in @('HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 8930',
                       'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 8930')) {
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

# ---------------------------------------------------------------------------------------------------------------------
# Window

function Write-Log([string]$Text) {
    $line = (Get-Date).ToString('HH:mm:ss') + '  ' + $Text
    $LogBox.AppendText($line + "`r`n")
    try { Add-Content -LiteralPath $LogFile -Value $line } catch { }
}

function Format-Size($Bytes) {
    return ('{0:N0} MB' -f ([double]$Bytes / 1MB))
}

function Set-Busy([bool]$Busy) {
    $InstallButton.Enabled = -not $Busy
    $RefreshButton.Enabled = -not $Busy
    $BrowseButton.Enabled = -not $Busy
    $PathBox.Enabled = -not $Busy
    $VersionCombo.Enabled = -not $Busy
    $CacheCheck.Enabled = -not $Busy
    $RatingsCheck.Enabled = -not $Busy
    if ($Busy) { $Form.Cursor = [System.Windows.Forms.Cursors]::AppStarting } else { $Form.Cursor = [System.Windows.Forms.Cursors]::Default }
}

function Update-InstalledLabel {
    $path = $PathBox.Text.Trim()
    if (-not (Test-CivFolder $path)) {
        $InstalledLabel.Text = 'Civilization V not found in this folder. Pick the folder that holds CivilizationV.exe.'
        $InstalledLabel.ForeColor = [System.Drawing.Color]::DarkRed
        return
    }
    $malros = @(Get-DlcPackages $path | Where-Object { $_.IsMalros })
    if ($malros.Count -eq 0) {
        $InstalledLabel.Text = 'Installed: no Malros Mod build.'
    } else {
        $InstalledLabel.Text = 'Installed: ' + (($malros | ForEach-Object { $_.Folder }) -join ', ')
    }
    $InstalledLabel.ForeColor = [System.Drawing.Color]::DarkGreen
}

function Update-Notes {
    $i = $VersionCombo.SelectedIndex
    if ($i -lt 0 -or $i -ge $script:Versions.Count) { $NotesBox.Text = ''; return }
    $v = $script:Versions[$i]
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
    $NotesBox.Text = ''
    $UpdateLink.Visible = $false
    Write-Log 'Getting the list of builds...'
    try {
        # Newest first. A deleted release takes its build out of the list.
        $releases = Get-Json "$ProjectApi/releases?per_page=100"
    } catch {
        Write-Log ('Could not get the list of builds: ' + $_.Exception.Message)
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
    foreach ($v in $script:Versions) {
        $VersionCombo.Items.Add(('{0}   ({1}, {2})' -f $v.version, $v.date, (Format-Size $v.size))) | Out-Null
    }
    if ($VersionCombo.Items.Count -gt 0) { $VersionCombo.SelectedIndex = 0 }
    Write-Log ('{0} build(s) available.' -f $script:Versions.Count)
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
    $Progress.Value = 0
    Set-Busy $false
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
    $i = $VersionCombo.SelectedIndex
    if ($i -lt 0 -or $i -ge $script:Versions.Count) {
        Fail 'No build selected. Click Refresh to get the list of builds.'
        return
    }
    $v = $script:Versions[$i]

    if (@(Get-Process -Name 'CivilizationV*' -ErrorAction SilentlyContinue).Count -gt 0) {
        Fail 'Civilization V is running. Close the game first.'
        return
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

    # Longest path once installed: the index stores the longest path inside the zip, top folder included.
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

    $text = "Install Malros Mod {0} into`r`n{1}?" -f $v.version, $dlc
    if ($malros.Count -gt 0) {
        $text += "`r`n`r`nThese builds will be moved to the folder {0} next to Assets (the game does not load them there; an earlier backup in it is deleted):`r`n  {1}" -f $BackupName, (($malros | ForEach-Object { $_.Folder }) -join "`r`n  ")
    }
    if ($others.Count -gt 0) {
        $text += "`r`n`r`nOther mod packs in Assets\DLC (they stay; the game loads them together with this mod, which usually does not work):`r`n  {0}" -f (($others | ForEach-Object { $_.Folder + '  (' + $_.PackageName + ')' }) -join "`r`n  ")
    }
    $answer = [System.Windows.Forms.MessageBox]::Show($Form, $text, 'Malros Mod Installer', 'YesNo', 'Question')
    if ($answer -ne 'Yes') { return }

    Set-Busy $true
    $LogBox.Clear()
    Write-Log ("Installing Malros Mod {0} into {1}" -f $v.version, $dlc)
    try { [IO.File]::WriteAllText($SettingsFile, $civ) } catch { }
    Remove-FolderQuietly $staging
    try { New-Item -ItemType Directory -Path $staging -Force | Out-Null } catch { Fail ("Could not create {0}: {1}" -f $staging, $_.Exception.Message); return }

    $zip = Join-Path $staging ([string]$v.file)
    $script:Job = @{ Version = $v; Civ = $civ; Dlc = $dlc; Staging = $staging; Backup = $backup; Zip = $zip; Malros = $malros }

    Write-Log ("Downloading {0} ({1})..." -f $v.file, (Format-Size $v.size))
    $script:Client = New-Object Net.WebClient
    $script:Client.Headers.Add('User-Agent', "MalrosInstaller/$InstallerVersion")
    $script:Client.add_DownloadProgressChanged({
        param($s, $e)
        $Progress.Value = [Math]::Min(70, [int]($e.ProgressPercentage * 0.7))
        $StatusLabel.Text = ('Downloading: {0} of {1}' -f (Format-Size $e.BytesReceived), (Format-Size $script:Job.Version.size))
    })
    $script:Client.add_DownloadFileCompleted({
        param($s, $e)
        if ($e.Error) { Fail ('The download failed: ' + $e.Error.Message); return }
        if ($e.Cancelled) { Fail 'The download was cancelled.'; return }
        Complete-Install
    })
    $script:Client.DownloadFileAsync([Uri][string]$v.url, $zip)
}

function Pump { [System.Windows.Forms.Application]::DoEvents() }

function Complete-Install {
    $job = $script:Job
    $v = $job.Version
    try {
        $StatusLabel.Text = 'Checking the download...'
        Pump
        $length = (Get-Item -LiteralPath $job.Zip).Length
        if ($length -ne [long]$v.size) { Fail ("The download has {0} bytes instead of {1}. Try again." -f $length, $v.size); return }
        $hash = (Get-FileHash -LiteralPath $job.Zip -Algorithm SHA256).Hash
        if ($hash -ne ([string]$v.sha256).ToUpperInvariant()) { Fail 'The download is damaged (checksum does not match). Try again.'; return }
        Write-Log 'Download complete and checked.'

        # Unpack entry by entry, so the progress bar moves and the window stays responsive.
        $StatusLabel.Text = 'Unpacking...'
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
                    $Progress.Value = 70 + [int](20 * $n / $count)
                    $StatusLabel.Text = ('Unpacking: {0} of {1} files' -f $n, $count)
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
        $Progress.Value = 92
        if ($job.Malros.Count -gt 0) {
            $StatusLabel.Text = 'Moving older builds to the backup...'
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

        $Progress.Value = 95
        if ($CacheCheck.Checked) {
            $cache = Join-Path ([Environment]::GetFolderPath('MyDocuments')) "My Games\Sid Meier's Civilization 5\cache"
            if (Test-Path -LiteralPath $cache) {
                $StatusLabel.Text = 'Clearing the game cache...'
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
                $StatusLabel.Text = 'Downloading the lobby ratings...'
                Pump
                $powershell = Join-Path $PSHOME 'powershell.exe'
                $output = & $powershell -NoProfile -ExecutionPolicy Bypass -File $ratings 2>&1
                foreach ($line in $output) { if ([string]$line) { Write-Log ([string]$line) } }
            }
        }

        $Progress.Value = 100
        $StatusLabel.Text = 'Done.'
        Write-Log ("Malros Mod {0} is installed. Start Civilization V." -f $v.version)
        Set-Busy $false
        Update-InstalledLabel
        [System.Windows.Forms.MessageBox]::Show($Form, ("Malros Mod {0} is installed.`r`n`r`nEveryone in a game needs the same build." -f $v.version), 'Malros Mod Installer', 'OK', 'Information') | Out-Null
    } catch {
        Fail ('Installation failed: ' + $_.Exception.Message)
    }
}

# ---------------------------------------------------------------------------------------------------------------------
# Layout

$Form = New-Object System.Windows.Forms.Form
$Form.Text = "Malros Mod Installer $InstallerVersion"
$Form.ClientSize = New-Object System.Drawing.Size(620, 600)
$Form.StartPosition = 'CenterScreen'
$Form.FormBorderStyle = 'FixedSingle'
$Form.MaximizeBox = $false
$Form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

function New-Label([string]$Text, [int]$X, [int]$Y, [int]$W) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $Text
    $l.Location = New-Object System.Drawing.Point($X, $Y)
    $l.Size = New-Object System.Drawing.Size($W, 20)
    $Form.Controls.Add($l)
    return $l
}

New-Label 'Civilization V folder (the one with CivilizationV.exe):' 12 12 596 | Out-Null
$PathBox = New-Object System.Windows.Forms.TextBox
$PathBox.Location = New-Object System.Drawing.Point(12, 34)
$PathBox.Size = New-Object System.Drawing.Size(500, 24)
$Form.Controls.Add($PathBox)
$BrowseButton = New-Object System.Windows.Forms.Button
$BrowseButton.Text = 'Browse...'
$BrowseButton.Location = New-Object System.Drawing.Point(518, 32)
$BrowseButton.Size = New-Object System.Drawing.Size(90, 27)
$Form.Controls.Add($BrowseButton)

$InstalledLabel = New-Label '' 12 64 596

New-Label 'Build:' 12 96 596 | Out-Null
$VersionCombo = New-Object System.Windows.Forms.ComboBox
$VersionCombo.DropDownStyle = 'DropDownList'
$VersionCombo.Location = New-Object System.Drawing.Point(12, 118)
$VersionCombo.Size = New-Object System.Drawing.Size(500, 24)
$Form.Controls.Add($VersionCombo)
$RefreshButton = New-Object System.Windows.Forms.Button
$RefreshButton.Text = 'Refresh'
$RefreshButton.Location = New-Object System.Drawing.Point(518, 116)
$RefreshButton.Size = New-Object System.Drawing.Size(90, 27)
$Form.Controls.Add($RefreshButton)

$NotesBox = New-Object System.Windows.Forms.TextBox
$NotesBox.Multiline = $true
$NotesBox.ReadOnly = $true
$NotesBox.ScrollBars = 'Vertical'
$NotesBox.Location = New-Object System.Drawing.Point(12, 150)
$NotesBox.Size = New-Object System.Drawing.Size(596, 130)
$Form.Controls.Add($NotesBox)

$CacheCheck = New-Object System.Windows.Forms.CheckBox
$CacheCheck.Text = 'Clear the game cache (recommended after every update)'
$CacheCheck.Checked = $true
$CacheCheck.Location = New-Object System.Drawing.Point(12, 290)
$CacheCheck.Size = New-Object System.Drawing.Size(596, 22)
$Form.Controls.Add($CacheCheck)
$RatingsCheck = New-Object System.Windows.Forms.CheckBox
$RatingsCheck.Text = 'Download the lobby ratings (UpdateRatings, only the host needs them)'
$RatingsCheck.Checked = $true
$RatingsCheck.Location = New-Object System.Drawing.Point(12, 314)
$RatingsCheck.Size = New-Object System.Drawing.Size(596, 22)
$Form.Controls.Add($RatingsCheck)

$InstallButton = New-Object System.Windows.Forms.Button
$InstallButton.Text = 'Install'
$InstallButton.Location = New-Object System.Drawing.Point(12, 344)
$InstallButton.Size = New-Object System.Drawing.Size(120, 32)
$Form.Controls.Add($InstallButton)
$StatusLabel = New-Label '' 142 351 466

$Progress = New-Object System.Windows.Forms.ProgressBar
$Progress.Location = New-Object System.Drawing.Point(12, 384)
$Progress.Size = New-Object System.Drawing.Size(596, 18)
$Progress.Maximum = 100
$Form.Controls.Add($Progress)

$LogBox = New-Object System.Windows.Forms.TextBox
$LogBox.Multiline = $true
$LogBox.ReadOnly = $true
$LogBox.ScrollBars = 'Vertical'
$LogBox.Location = New-Object System.Drawing.Point(12, 410)
$LogBox.Size = New-Object System.Drawing.Size(596, 150)
$Form.Controls.Add($LogBox)

$UpdateLink = New-Object System.Windows.Forms.LinkLabel
$UpdateLink.Location = New-Object System.Drawing.Point(12, 568)
$UpdateLink.Size = New-Object System.Drawing.Size(596, 22)
$UpdateLink.Visible = $false
$Form.Controls.Add($UpdateLink)

$BrowseButton.add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Pick the Civilization V folder (it holds CivilizationV.exe and the Assets folder).'
    if (Test-Path -LiteralPath $PathBox.Text) { $dialog.SelectedPath = $PathBox.Text }
    if ($dialog.ShowDialog($Form) -eq 'OK') {
        $PathBox.Text = $dialog.SelectedPath
        Update-InstalledLabel
    }
})
$PathBox.add_Leave({ Update-InstalledLabel })
$RefreshButton.add_Click({ try { Load-Index } catch { Fail ('Could not read the list of builds: ' + $_.Exception.Message) } })
$VersionCombo.add_SelectedIndexChanged({ Update-Notes })
$InstallButton.add_Click({ try { Start-Install } catch { Fail ('Installation failed: ' + $_.Exception.Message) } })
$UpdateLink.add_LinkClicked({ if ($UpdateLink.Tag) { Start-Process ([string]$UpdateLink.Tag) } })
$Form.add_FormClosing({
    param($s, $e)
    if (-not $InstallButton.Enabled -and $script:Job) {
        $answer = [System.Windows.Forms.MessageBox]::Show($Form, 'The installation is still running. Close anyway?', 'Malros Mod Installer', 'YesNo', 'Warning')
        if ($answer -ne 'Yes') { $e.Cancel = $true; return }
        if ($script:Client) { $script:Client.CancelAsync() }
    }
})
$Form.add_Shown({
    Write-Log "Malros Mod Installer $InstallerVersion"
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
    Update-InstalledLabel
    try { Load-Index } catch { Write-Log ('Could not read the list of builds: ' + $_.Exception.Message) }
})

try {
    [System.Windows.Forms.Application]::Run($Form)
} catch {
    [System.Windows.Forms.MessageBox]::Show(('The installer stopped with an error: ' + $_.Exception.Message), 'Malros Mod Installer', 'OK', 'Error') | Out-Null
}
