$ErrorActionPreference='Stop'
Get-ChildItem $PSScriptRoot/kit/*.ps1 | ForEach-Object {
 $errors=$null; $tokens=$null
 $null=[Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$tokens,[ref]$errors)
 if ($errors) { throw $errors }
 Write-Host "Parsed $($_.Name)"
}
. "$PSScriptRoot/kit/config.ps1"
$dir=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$p="$dir/config.json"
$entry=[pscustomobject]@{command='C:\Example path\python.exe';args=@('server.py')}
try {
 Update-CadConfig $p $entry
 if (!(Test-Path $p)) { throw 'Missing config' }
 foreach ($text in @('', '{"preferences":{"a":true},"mcpServers":{"other":{"command":"ok"}}}')) {
  [IO.File]::WriteAllText($p,$text)
  Update-CadConfig $p $entry
  Update-CadConfig $p $entry
  $cfg=Get-Content $p -Raw | ConvertFrom-Json
  if ($cfg.mcpServers.cadlink.command -ne $entry.command) { throw 'Insert failed' }
  Update-CadConfig $p $null
  $cfg=Get-Content $p -Raw | ConvertFrom-Json
  if ($cfg.mcpServers.cadlink -or ($text -and (!$cfg.preferences.a -or $cfg.mcpServers.other.command -ne 'ok'))) { throw 'Preservation failed' }
 }
 [IO.File]::WriteAllText($p,'{bad')
 $caught=$false
 try { Update-CadConfig $p $entry } catch { $caught=$true }
 if (!$caught -or [IO.File]::ReadAllText($p) -ne '{bad') { throw 'Bad JSON handling' }
 if (@(Get-ChildItem $dir -Filter '*.bak').Count -ne 4) { throw 'Backup count' }
 Write-Host 'PASS: merge, backup, idempotency, removal, empty, missing and invalid config'
} finally { Remove-Item $dir -Recurse -Force }
