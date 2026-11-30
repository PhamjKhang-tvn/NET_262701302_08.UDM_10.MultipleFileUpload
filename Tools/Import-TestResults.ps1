param([Parameter(Mandatory=$true)][string]$ResultJson, [string]$Workbook)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not $Workbook) { $Workbook = Join-Path $root 'Extra\TestCases\UDM10_Test_Cases.xlsx' }
$Workbook = (Resolve-Path -LiteralPath $Workbook).Path
$ResultJson = (Resolve-Path -LiteralPath $ResultJson).Path
$data = Get-Content -LiteralPath $ResultJson -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $data.StartedUtc -or -not $data.Records) { throw 'Invalid results.json: missing StartedUtc or Records.' }
$runDir = Split-Path $ResultJson -Parent
$runId = Split-Path $runDir -Leaf
$rootPrefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
$evidence = $runDir
if ($runDir.StartsWith($rootPrefix,[StringComparison]::OrdinalIgnoreCase)) {
    $evidence = $runDir.Substring($rootPrefix.Length).Replace('\','/')
}
$utc = ([DateTimeOffset]$data.StartedUtc).UtcDateTime.ToString("yyyy-MM-dd HH:mm:ss 'UTC'",[Globalization.CultureInfo]::InvariantCulture)
$ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$temp = $Workbook + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
$zip = $null
$sharedStrings = @()

function Read-XmlEntry([string]$path) {
    $entry = $zip.GetEntry($path)
    if (-not $entry) { throw ('Missing workbook entry: ' + $path) }
    $reader = New-Object IO.StreamReader($entry.Open())
    try {
        $xml = New-Object Xml.XmlDocument
        $xml.PreserveWhitespace = $true
        $xml.LoadXml($reader.ReadToEnd())
        return ,$xml
    } finally { $reader.Dispose() }
}
function Save-XmlEntry([string]$path,[xml]$xml) {
    $old = $zip.GetEntry($path)
    if ($old) { $old.Delete() }
    $entry = $zip.CreateEntry($path,[IO.Compression.CompressionLevel]::Optimal)
    $stream = $entry.Open()
    try {
        $settings = New-Object Xml.XmlWriterSettings
        $settings.Encoding = New-Object Text.UTF8Encoding($false)
        $writer = [Xml.XmlWriter]::Create($stream,$settings)
        try { $xml.Save($writer) } finally { $writer.Dispose() }
    } finally { $stream.Dispose() }
}
function New-NamespaceManager([xml]$xml) {
    $manager = New-Object Xml.XmlNamespaceManager($xml.NameTable)
    $manager.AddNamespace('x',$ns)
    return ,$manager
}
function Read-StringNode($node,$manager) {
    if (-not $node) { return '' }
    # Shared or inline text may contain rich-text runs; ignore phonetic runs.
    return (($node.SelectNodes('x:t | x:r/x:t',$manager) | ForEach-Object { $_.InnerText }) -join '')
}
function Cell-Text([xml]$xml,[string]$address) {
    $manager = New-NamespaceManager $xml
    $cell = $xml.SelectSingleNode('/x:worksheet/x:sheetData/x:row/x:c[@r="'+$address+'"]',$manager)
    if (-not $cell) { return '' }
    if ($cell.GetAttribute('t') -eq 'inlineStr') { return (Read-StringNode ($cell.SelectSingleNode('x:is',$manager)) $manager) }
    $v = $cell.SelectSingleNode('x:v',$manager)
    if (-not $v) { return '' }
    if ($cell.GetAttribute('t') -eq 's') {
        $index = 0
        if (-not [int]::TryParse($v.InnerText,[ref]$index) -or $index -lt 0 -or $index -ge $sharedStrings.Count) {
            throw ('Invalid shared string index at ' + $address)
        }
        return [string]$sharedStrings[$index]
    }
    return [string]$v.InnerText
}
function Get-ColumnNumber([string]$address) {
    $n = 0
    foreach ($c in ([regex]::Match($address,'^[A-Z]+').Value).ToCharArray()) { $n = 26*$n + ([int]$c - [int][char]'A' + 1) }
    return $n
}
function Set-Text([xml]$xml,[string]$address,[string]$value) {
    $manager = New-NamespaceManager $xml
    $cell = $xml.SelectSingleNode('/x:worksheet/x:sheetData/x:row/x:c[@r="'+$address+'"]',$manager)
    if (-not $cell) {
        $rowNumber = [regex]::Match($address,'[0-9]+').Value
        $row = $xml.SelectSingleNode('/x:worksheet/x:sheetData/x:row[@r="'+$rowNumber+'"]',$manager)
        if (-not $row) { throw ('Missing expected worksheet row: ' + $rowNumber) }
        $cell = $xml.CreateElement('c',$ns)
        $cell.SetAttribute('r',$address)
        # Insert in increasing column order (Excel requires ordered cells).
        $column = Get-ColumnNumber $address
        $next = $null
        foreach ($existing in $row.SelectNodes('x:c',$manager)) {
            if ((Get-ColumnNumber ($existing.GetAttribute('r'))) -gt $column) { $next = $existing; break }
        }
        if ($next) { [void]$row.InsertBefore($cell,$next) } else { [void]$row.AppendChild($cell) }
    }
    # Preserve formatting, attributes, and hyperlinks. Replace only value payload.
    while ($cell.HasChildNodes) { [void]$cell.RemoveChild($cell.FirstChild) }
    $cell.SetAttribute('t','inlineStr')
    $inline = $xml.CreateElement('is',$ns)
    $text = $xml.CreateElement('t',$ns)
    $text.InnerText = $value
    [void]$inline.AppendChild($text)
    [void]$cell.AppendChild($inline)
}
function Get-TestRows([xml]$xml,[string]$idPattern) {
    $manager = New-NamespaceManager $xml
    $map = @{}
    $header = $false
    foreach ($cell in $xml.SelectNodes('/x:worksheet/x:sheetData/x:row/x:c',$manager)) {
        $address = $cell.GetAttribute('r')
        if ($address -notmatch '^B([0-9]+)$') { continue }
        $rowNumber = $Matches[1]
        $id = (Cell-Text $xml $address).Trim()
        if ($id -eq 'No' -and (Cell-Text $xml ('G'+$rowNumber)) -eq 'Test Result 1' -and (Cell-Text $xml ('J'+$rowNumber)) -eq 'Stage') { $header = $true }
        if ($id -notmatch $idPattern) { continue }
        if ($map.ContainsKey($id)) { throw ('Duplicate Test ID in workbook: ' + $id) }
        $map[$id] = $rowNumber
    }
    if (-not $header) { throw 'Unexpected workbook layout: expected No in B, Test Result 1 in G, Stage in J.' }
    return ,$map
}
function Set-TestResult([xml]$sheet,[string]$row,[string]$actual,[string]$stage) {
    # Idempotent: re-importing the same run updates the same result slot.
    $column = $null
    foreach ($slot in @('G','H','I')) {
        if ((Cell-Text $sheet ($slot+$row)).StartsWith($runId+' | ',[StringComparison]::Ordinal)) { $column = $slot; break }
    }
    if (-not $column) {
        foreach ($slot in @('G','H','I')) {
            if ([string]::IsNullOrWhiteSpace((Cell-Text $sheet ($slot+$row)))) { $column = $slot; break }
        }
    }
    if (-not $column) { $column = 'I' }
    Set-Text $sheet ($column+$row) $actual
    Set-Text $sheet ('J'+$row) $stage
}
try {
    Copy-Item -LiteralPath $Workbook -Destination $temp
    $zip = [IO.Compression.ZipFile]::Open($temp,[IO.Compression.ZipArchiveMode]::Update)
    if ($zip.GetEntry('xl/sharedStrings.xml')) {
        $ss = Read-XmlEntry 'xl/sharedStrings.xml'
        $manager = New-NamespaceManager $ss
        $sharedStrings = @($ss.SelectNodes('/x:sst/x:si',$manager) | ForEach-Object { Read-StringNode $_ $manager })
    }
    $workbookXml = Read-XmlEntry 'xl/workbook.xml'
    $relations = Read-XmlEntry 'xl/_rels/workbook.xml.rels'
    $manager = New-NamespaceManager $workbookXml
    $paths = @{}
    $baseUri = [Uri]'https://workbook.invalid/xl/workbook.xml'
    foreach ($sheet in $workbookXml.SelectNodes('/x:workbook/x:sheets/x:sheet',$manager)) {
        $rid = $sheet.GetAttribute('id','http://schemas.openxmlformats.org/officeDocument/2006/relationships')
        $rel = $relations.DocumentElement.ChildNodes | Where-Object { $_ -is [Xml.XmlElement] -and $_.GetAttribute('Id') -eq $rid } | Select-Object -First 1
        if (-not $rel) { throw ('Missing worksheet relationship: ' + $rid) }
        $target = $rel.GetAttribute('Target')
        $path = [Uri]::UnescapeDataString(([Uri]::new($baseUri,$target)).AbsolutePath).TrimStart('/')
        $paths[$sheet.GetAttribute('name')] = $path
    }
    $mainName = 'Danh Sách Test_Case'
    if (-not $paths.ContainsKey($mainName)) { throw ('Missing test list worksheet: ' + $mainName) }
    $mainPath = $paths[$mainName]
    $main = Read-XmlEntry $mainPath
    $mainRows = Get-TestRows $main '^TC_[0-9]{2}$'
    $reg = $null
    if ($paths.ContainsKey('Regression_TV1')) {
        $regPath = $paths['Regression_TV1']
        $reg = Read-XmlEntry $regPath
        $regRows = Get-TestRows $reg '^REG_TV1_[0-9]{2}$'
    }
    $seen = @{}
    $imported = 0
    foreach ($result in $data.Records) {
        $id = ([string]$result.Id).Trim()
        if ($seen.ContainsKey($id)) { throw ('Duplicate result ID: ' + $id) }
        $seen[$id] = $true
        $stage = [string]$result.Stage
        if ($stage -notin @('PASSED','FAILED')) { throw ('Unexpected result stage: ' + $id + ' / ' + $stage) }
        if ($null -eq $result.Seconds) { throw ('Missing duration: ' + $id) }
        $seconds = ([double]$result.Seconds).ToString('0.000',[Globalization.CultureInfo]::InvariantCulture)
        $actual = "$runId | $utc | $stage | $seconds s | " + [string]$result.Actual
        $proofFile = Join-Path $runDir ($id+'.txt')
        if (-not (Test-Path -LiteralPath $proofFile -PathType Leaf)) { throw ('Missing test evidence: ' + $proofFile) }
        $proofRef = $evidence.TrimEnd([char[]]@('/','\')) + '/' + $id + '.txt'
        if ($id -match '^TC_(0[1-8])$') { throw ('Manual GUI/LAN test cannot be updated by the automated importer: ' + $id) }
        if ($id -match '^TC_[0-9]{2}$') {
            if (-not $mainRows.ContainsKey($id)) { throw ('Test ID not found in main worksheet: ' + $id) }
            Set-TestResult $main ($mainRows[$id]) $actual $stage
            if (-not $paths.ContainsKey($id)) { throw ('Missing proof worksheet: ' + $id) }
            $proof = Read-XmlEntry $paths[$id]
            Set-Text $proof 'B7' (($utc + ' | ' + [string]$data.Environment).Replace('; CPU=',"`nCPU="))
            Set-Text $proof 'B9' $actual
            Set-Text $proof 'B11' $proofRef
            Save-XmlEntry $paths[$id] $proof
        } elseif ($id -match '^REG_TV1_[0-9]{2}$') {
            if (-not $reg) { throw 'Missing Regression_TV1 worksheet. Replace workbook with the repaired version.' }
            if (-not $regRows.ContainsKey($id)) { throw ('Regression ID not found: ' + $id) }
            Set-TestResult $reg ($regRows[$id]) $actual $stage
            Set-Text $reg ('K'+$regRows[$id]) $proofRef
        } else { throw ('Unsupported automated test ID: ' + $id) }
        $imported++
    }
    Save-XmlEntry $mainPath $main
    if ($reg) { Save-XmlEntry $regPath $reg }
    # Shared string references may have changed to inline strings. The optional
    # total-reference count can become stale, so remove it; indices stay intact.
    if ($zip.GetEntry('xl/sharedStrings.xml')) {
        $ss.DocumentElement.RemoveAttribute('count')
        Save-XmlEntry 'xl/sharedStrings.xml' $ss
    }
    $zip.Dispose(); $zip = $null
    $backup = Join-Path $runDir 'test-cases-before-import.xlsx'
    if (Test-Path -LiteralPath $backup) {
        $backup = Join-Path $runDir ('test-cases-before-import-' + [Guid]::NewGuid().ToString('N').Substring(0,12) + '.xlsx')
    }
    # Replace only after the complete temporary workbook has been written.
    # The original remains intact if Excel locks it or validation fails.
    [IO.File]::Replace($temp,$Workbook,$backup)
    Write-Host ("Imported $imported actual results into $Workbook") -ForegroundColor Green
    Write-Host ('Backup: ' + $backup)
} finally {
    if ($zip) { $zip.Dispose() }
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
}
