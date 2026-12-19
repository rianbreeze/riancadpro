function Update-CadConfig {
    param([string]$Path, $Entry)
    $ErrorActionPreference = 'Stop'
    $exists = Test-Path -LiteralPath $Path
    $config = [pscustomobject]@{}
    if ($exists) {
        $raw = [IO.File]::ReadAllText($Path)
        if ($raw.Trim()) {
            if (!$raw.TrimStart().StartsWith('{')) { throw "Expected JSON object: $Path" }
            $config = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
        }
    }
    if ($null -eq $config.mcpServers) {
        if (!$Entry) { return }
        $config | Add-Member NoteProperty mcpServers ([pscustomobject]@{}) -Force
    }
    if ($config.mcpServers -isnot [pscustomobject]) { throw "Invalid mcpServers: $Path" }
    if ($Entry) {
        if (($config.mcpServers.riancad | ConvertTo-Json -Compress -Depth 20) -eq ($Entry | ConvertTo-Json -Compress -Depth 20)) { return }
        $config.mcpServers | Add-Member NoteProperty riancad $Entry -Force
    } elseif ($config.mcpServers.PSObject.Properties['riancad']) {
        $config.mcpServers.PSObject.Properties.Remove('riancad')
    } else { return }
    $text = ConvertTo-Json -InputObject $config -Depth 100
    $dir = Split-Path -Parent $Path
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    $temp = "$Path.$([guid]::NewGuid()).tmp"
    [IO.File]::WriteAllText($temp,$text,[Text.UTF8Encoding]::new($false))
    if ($exists) { [IO.File]::Replace($temp,$Path,"$Path.$([guid]::NewGuid()).bak") }
    else { [IO.File]::Move($temp,$Path) }
    Write-Host "Updated $Path"
}
