$ErrorActionPreference='Stop'
$line=$layer=$null
try {
    $app=[Runtime.InteropServices.Marshal]::GetActiveObject('AutoCAD.Application')
    $doc=$app.ActiveDocument
    if (!$doc -or $doc.ModelSpace.Count -gt 0 -or $doc.Path) { throw 'Use a blank unsaved disposable drawing.' }
    $doc.StartUndoMark()
    try {
        $name='RIANCAD_'+[guid]::NewGuid().ToString('N')
        $layer=$doc.Layers.Add($name)
        $line=$doc.ModelSpace.AddLine([double[]](0,0,0),[double[]](10,0,0))
        $line.Layer=$name
        if ($line.Layer -ne $name -or $line.Length -ne 10) { throw 'Geometry check failed' }
    } finally {
        try { if ($line) { $line.Delete() } } finally {
            try { if ($layer) { $layer.Delete() } } finally { $doc.EndUndoMark() }
        }
    }
    Write-Host "PASS: AutoCAD $($app.Version) - test line and layer created and removed. Discard this drawing."
} catch { Write-Host "FAIL: $_ Open full AutoCAD and a blank unsaved drawing."; exit 1 }
