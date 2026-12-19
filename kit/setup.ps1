param([ValidateSet('INSTALL','FIX-CONFIG','UNINSTALL')][string]$Mode='INSTALL')
$ErrorActionPreference='Continue'
$ProgressPreference='SilentlyContinue'
. "$PSScriptRoot\config.ps1"
$root=Join-Path $env:LOCALAPPDATA RianCAD
$log="$root\setup.log"
$state="$root\entry.json"
$source="$PSScriptRoot\source"
$classic="$env:LOCALAPPDATA\AnthropicClaude\claude.exe"
$failed=$false
function Get-ConfigPaths {
    "$env:APPDATA\Claude\claude_desktop_config.json"
    $dirs=@(Get-ChildItem "$env:LOCALAPPDATA\Packages\Claude_*" -Directory -ErrorAction SilentlyContinue | ForEach-Object FullName)
    if ($script:pkg) { $dirs+="$env:LOCALAPPDATA\Packages\$($script:pkg.PackageFamilyName)" }
    foreach ($d in ($dirs | Sort-Object -Unique)) { "$d\LocalCache\Roaming\Claude\claude_desktop_config.json" }
}
function Get-VerifiedFile($Url,$Path,$Hash) {
    Write-Host "Fetching $Url"
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Path -ErrorAction Stop
    $actual=(Get-FileHash -LiteralPath $Path -Algorithm SHA256 -ErrorAction Stop).Hash
    if ($actual -ne $Hash) { Remove-Item -LiteralPath $Path; throw "SHA256 mismatch $Path expected $Hash got $actual" }
}
function Get-Desktop {
    $script:pkg=Get-AppxPackage -Name Claude -ErrorAction SilentlyContinue | Select-Object -First 1
    foreach ($exe in @("$env:LOCALAPPDATA\AnthropicClaude\claude.exe","$env:LOCALAPPDATA\Programs\Claude\Claude.exe","$env:LOCALAPPDATA\Claude\Claude.exe","$env:ProgramFiles\Claude\Claude.exe")) {
        if (Test-Path -LiteralPath $exe) { $script:classic=$exe; break }
    }
}
function Get-DesktopProcess {
    Get-Process -Name Claude -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $classic -or ($pkg -and $_.Path -like "$($pkg.InstallLocation)\*") -or $_.Path -like "$env:LOCALAPPDATA\AnthropicClaude\*" }
}
function Start-Desktop {
    if ($pkg) { Start-Process explorer.exe -ArgumentList "shell:AppsFolder\$aumid" -ErrorAction Stop }
    else { Start-Process -FilePath $classic -ErrorAction Stop }
}
function Set-Profile {
    $profileData=Get-Content "$source\profile.json" -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    $id=$profileData.id
    if ($id -notin 'link','cad','multi','pro','water') { throw 'Unknown profile' }
    $install="$root\$id"
    $python="$env:LOCALAPPDATA\Programs\Python\Python312\python.exe"
    if (!(Test-Path $python)) {
        Get-VerifiedFile 'https://www.python.org/ftp/python/3.12.10/python-3.12.10-amd64.exe' "$root\python.exe" '67B5635E80EA51072B87941312D00EC8927C4DB9BA18938F7AD2D27B328B95FB'
        $run=Start-Process "$root\python.exe" -ArgumentList '/quiet InstallAllUsers=0 Include_launcher=0 Include_test=0 PrependPath=0 AssociateFiles=0' -Wait -PassThru -ErrorAction Stop
        if ($run.ExitCode -notin 0,3010) { throw "Python installer exit $($run.ExitCode)" }
    }
    if (!(Test-Path $python)) { throw 'Cannot find per-user Python 3.12. Check existing Python install.' }
    Get-VerifiedFile 'https://files.pythonhosted.org/packages/38/82/94f08992eeb193dc3d5baac437d1867cd37f040f34c7b1a4b1bde2bc4b4b/uv-0.8.22-py3-none-win_amd64.whl' "$root\uv.zip" 'cda349c9ea53644d8d9ceae30db71616b733eb5330375ab4259765aef494b74e'
    Expand-Archive -LiteralPath "$root\uv.zip" -DestinationPath "$root\uv" -Force -ErrorAction Stop
    $uv=(Get-ChildItem "$root\uv" -Recurse -Filter uv.exe | Select-Object -First 1).FullName
    if (!$uv) { throw 'Missing uv.exe' }
    $env:UV_PYTHON_DOWNLOADS='never'
    $env:UV_NO_CONFIG='1'
    $env:PATH="$($root)\uv;$(Split-Path $python);$env:PATH"
    $stage="$install\$([guid]::NewGuid().ToString('N').Substring(0,8))"
    [IO.Directory]::CreateDirectory($stage) | Out-Null
    foreach ($item in $profileData.hashes.psobject.Properties) {
        $file=[IO.Path]::GetFullPath("$stage\$($item.Name)")
        if (!$file.StartsWith("$stage\") -or $item.Name.Contains(':')) { throw 'Unsafe path' }
        [IO.Directory]::CreateDirectory((Split-Path $file)) | Out-Null
        Copy-Item -LiteralPath "$source\$($item.Name)" -Destination $file -ErrorAction Stop
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256 -ErrorAction Stop).Hash -ne $item.Value) { throw "Source checksum mismatch: $file" }
    }
    if ($id -eq 'multi') {
        foreach ($f in @("$stage\src\config.json","$stage\src\server.py")) {
            Copy-Item $f "$f.bak" -ErrorAction Stop
            $text=[IO.File]::ReadAllText($f).Replace('"allow_arbitrary_paths": true','"allow_arbitrary_paths": false').Replace('web_thread.start()','pass  # RianCAD: dashboard disabled')
            [IO.File]::WriteAllText($f,$text,[Text.UTF8Encoding]::new($false))
        }
    }
    & $uv venv --python $python "$stage\venv" | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'uv venv failed' }
    $cmd="$stage\venv\Scripts\python.exe"
    & $uv pip install --python $cmd --require-hashes --only-binary :all: --no-deps -r "$stage\requirements.txt" | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Wheel verification/install failed' }
    & $uv pip check --python $cmd | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Dependency check failed' }
    $vars=@{PYTHONUTF8='1';PYTHONNOUSERSITE='1';AUTOCAD_MCP_BACKEND='com';MCP_TRANSPORT='stdio'}
    $arguments=@("$stage\server.py")
    if ($id -in 'multi','cad') { $arguments=@("$stage\src\server.py") }
    if ($id -eq 'water') { $vars.AUTOCAD_MCP_BACKEND='ezdxf'; $arguments=@('-m','autocad_mcp'); $vars.PYTHONPATH="$stage\src" }
    return [pscustomobject]@{command=$cmd;args=$arguments;env=$vars}
}
[IO.Directory]::CreateDirectory($root) | Out-Null
Start-Transcript -Path $log -Append -ErrorAction Stop
try {
    [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
    Get-Desktop
    if ($Mode -eq 'UNINSTALL') {
        if (Get-DesktopProcess) { throw 'Quit Claude Desktop first.' }
        foreach ($p in Get-ConfigPaths) { Update-CadConfig $p $null }
    } else {
        if ($Mode -eq 'INSTALL') {
            Get-Content "$PSScriptRoot\SELECTED.txt" -ErrorAction Stop
            Write-Host 'Developer preview. Only use trusted packages. Save work first. Third-party tools have their own permissions.'
            if ((Read-Host 'Install selected server, prerequisites and restart Claude Desktop? [Y/N]') -ne 'Y') { return }
            if (Get-ChildItem 'HKLM:\SOFTWARE\Autodesk\AutoCAD LT' -ErrorAction SilentlyContinue) { Write-Warning 'AutoCAD LT unsupported: full COM required.' }
            if (!$pkg -and !(Test-Path $classic)) {
                Get-VerifiedFile 'https://downloads.claude.ai/releases/win32/x64/6.28899.6/Claude-2f5fc59b2d1c672dd9dced86720c50f48cca0cf9.msix' "$root\Claude.msix" 'D95045A5354F2058FC380B5F1400AD3B66C841692644CB4C0C70CA3D4B6CCD5A'
                Add-AppxPackage -Path "$root\Claude.msix" -ErrorAction Stop
                Get-Desktop
            }
            $entry=Set-Profile
        } else { $entry=Get-Content $state -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop }
        if (!$entry.command -or !(Test-Path -LiteralPath $entry.command)) { throw 'Missing profile. Run INSTALL.bat.' }
        if ($pkg) {
            $aumid=(Get-StartApps | Where-Object AppID -like "$($pkg.PackageFamilyName)!*" | Select-Object -First 1).AppID
            if (!$aumid) { throw 'Claude Desktop Start menu entry unavailable. Open Claude once, then retry.' }
        } elseif (!(Test-Path $classic)) { throw 'Claude Desktop not found.' }
        if (Test-Path $state) { Copy-Item $state "$state.$([guid]::NewGuid()).bak" -ErrorAction Stop }
        $entry | ConvertTo-Json -Depth 10 | Set-Content $state -Encoding UTF8 -ErrorAction Stop
        try {
            Get-DesktopProcess | Stop-Process -Force -ErrorAction Stop
            Start-Sleep 2
            foreach ($p in Get-ConfigPaths) { Update-CadConfig $p $entry }
        } finally {
            $launch=Get-Date
            Start-Desktop
        }
        Start-Sleep 7
        if (!(Get-DesktopProcess)) { Start-Desktop; Start-Sleep 6 }
        if (!(Get-DesktopProcess)) { throw 'Claude Desktop process not detected. Open from Start, then run FIX-CONFIG.bat.' }
        $loaded=$false
        $fresh=$false
        do {
            foreach ($p in Get-ConfigPaths) {
                Update-CadConfig $p $entry
                $file=Get-Item -LiteralPath "$(Split-Path $p)\logs\mcp-server-riancad.log" -ErrorAction SilentlyContinue
                if ($file -and $file.LastWriteTime -ge $launch) {
                    $fresh=$true
                    foreach ($line in (Get-Content -LiteralPath $file.FullName -Tail 150 -ErrorAction SilentlyContinue)) {
                        if ($line -match '^(\d{4}-\d\d-\d\dT\S+).*Message from server.*(serverInfo|"tools"\s*:)') {
                            $stamp=[datetimeoffset]::MinValue
                            if ([datetimeoffset]::TryParse($Matches[1],[ref]$stamp) -and $stamp.LocalDateTime -ge $launch) { $loaded=$true }
                        }
                    }
                }
            }
            if (!$loaded) { Start-Sleep 3 }
        } while (!$loaded -and (Get-Date) -lt $launch.AddSeconds(90))
        if ($loaded) { Write-Host 'Claude loaded the server. COM still needs testing.' }
        elseif ($fresh) { Write-Warning 'New riancad log but no verified handshake. Check Settings > Developer and mcp-server-riancad.log.'; $failed=$true }
        else { Write-Warning 'No new mcp-server-riancad.log in 90s. Sign in to Claude Desktop, then run FIX-CONFIG.bat.'; $failed=$true }
        Write-Host '1. Open full AutoCAD with a blank unsaved drawing. 2. Run TEST.bat. 3. Ask Claude: Report my active drawing and units.'
    }
} catch { $failed=$true; Write-Host "FAIL: $_ See $log" } finally { Stop-Transcript }
if ($failed) { exit 1 }
if ($Mode -eq 'UNINSTALL') { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction Stop; Write-Host 'RianCAD removed.' }
