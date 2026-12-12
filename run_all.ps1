# =====================================================================
#  MOVIE THEATER MANAGEMENT SYSTEM - SQL Server (LocalDB) + Web CRUD
#  Connects to SQL Server LocalDB using the built-in .NET SqlClient.
#  Work: 1) Run the migration script to create MovieTheaterDB
#        2) Open the CRUD web page in the browser (127.0.0.1:5000)
# =====================================================================
$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot
Add-Type -AssemblyName System.Data

$script:Server = '(localdb)\MSSQLLocalDB'
$script:DbName = 'MovieTheaterDB'

function New-Conn([string]$Database) {
    $cs = "Server=$script:Server;Database=$Database;Integrated Security=True;Connect Timeout=30"
    return New-Object System.Data.SqlClient.SqlConnection($cs)
}

function Open-WithRetry([System.Data.SqlClient.SqlConnection]$Conn) {
    for ($i = 1; $i -le 8; $i++) {
        try { $Conn.Open(); return }
        catch {
            if ($i -eq 8) { throw }
            Write-Host "Starting LocalDB, please wait... ($i)"
            Start-Sleep -Seconds 5
        }
    }
}

# ---------------- 1) MIGRATION ----------------
Write-Host '=================================================='
Write-Host ' Movie Theater Management System'
Write-Host ' Developed by: Areesha Safeer (Roll No. 36, IT 2nd Semester)'
Write-Host ' Please wait while the database is prepared.'
Write-Host '=================================================='
Write-Host ''
Write-Host 'Step 1: Creating database on SQL Server (LocalDB)...'

$sql = Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot 'SQLServer_Migration.sql')
$batches = [regex]::Split($sql, '(?im)^\s*GO\s*$') | Where-Object { $_.Trim() -ne '' }

$conn = New-Conn 'master'
Open-WithRetry $conn
try {
    foreach ($batch in $batches) {
        $cmd = $conn.CreateCommand()
        $cmd.CommandText = $batch
        $cmd.CommandTimeout = 120
        $reader = $cmd.ExecuteReader()
        try {
            do {
                while ($reader.Read()) {
                    $vals = @()
                    for ($c = 0; $c -lt $reader.FieldCount; $c++) {
                        if ($reader.IsDBNull($c)) { $vals += '' } else { $vals += [string]$reader.GetValue($c) }
                    }
                    Write-Host ($vals -join ' | ')
                }
            } while ($reader.NextResult())
        } finally { $reader.Close() }
    }
} finally { $conn.Close() }

Write-Host ''
Write-Host 'MIGRATION COMPLETE: MovieTheaterDB has been created on SQL Server.'
Write-Host ''

# ---------------- helpers for web page ----------------
function Invoke-Query([string]$Sql, [hashtable]$Params) {
    $c = New-Conn $script:DbName
    $c.Open()
    try {
        $cmd = $c.CreateCommand()
        $cmd.CommandText = $Sql
        if ($Params) {
            foreach ($k in $Params.Keys) {
                $val = $Params[$k]
                if ($null -eq $val) { $val = [DBNull]::Value }
                [void]$cmd.Parameters.AddWithValue("@$k", $val)
            }
        }
        $adapter = New-Object System.Data.SqlClient.SqlDataAdapter($cmd)
        $table = New-Object System.Data.DataTable
        [void]$adapter.Fill($table)
        return ,$table
    } finally { $c.Close() }
}

function Invoke-NonQuery([string]$Sql, [hashtable]$Params) {
    $c = New-Conn $script:DbName
    $c.Open()
    try {
        $cmd = $c.CreateCommand()
        $cmd.CommandText = $Sql
        if ($Params) {
            foreach ($k in $Params.Keys) {
                $val = $Params[$k]
                if ($null -eq $val) { $val = [DBNull]::Value }
                [void]$cmd.Parameters.AddWithValue("@$k", $val)
            }
        }
        return $cmd.ExecuteNonQuery()
    } finally { $c.Close() }
}

function Get-Tables {
    $dt = Invoke-Query "SELECT t.name AS name FROM sys.tables t WHERE t.is_ms_shipped = 0 ORDER BY t.name" $null
    $names = @()
    foreach ($r in $dt.Rows) { $names += [string]$r['name'] }
    return $names
}

function Get-Columns([string]$Table) {
    $sql = @"
SELECT c.name AS name, ty.name AS type, c.is_identity AS is_identity,
       c.is_nullable AS is_nullable,
       CASE WHEN pk.column_id IS NULL THEN 0 ELSE 1 END AS is_pk
FROM sys.columns c
JOIN sys.types ty ON ty.user_type_id = c.user_type_id
LEFT JOIN (
    SELECT ic.object_id, ic.column_id
    FROM sys.indexes i
    JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
    WHERE i.is_primary_key = 1
) pk ON pk.object_id = c.object_id AND pk.column_id = c.column_id
WHERE c.object_id = OBJECT_ID(@t)
ORDER BY c.column_id
"@
    $dt = Invoke-Query $sql @{ t = "dbo.$Table" }
    $cols = @()
    foreach ($r in $dt.Rows) {
        $cols += [PSCustomObject]@{
            Name       = [string]$r['name']
            Type       = [string]$r['type']
            IsIdentity = [bool]$r['is_identity']
            IsNullable = [bool]$r['is_nullable']
            IsPk       = ([int]$r['is_pk'] -eq 1)
        }
    }
    return $cols
}

function Q([string]$Ident) { return '[' + $Ident.Replace(']', ']]') + ']' }
function HtmlEnc([object]$Value) {
    if ($null -eq $Value -or $Value -is [DBNull]) { return '' }
    return [System.Net.WebUtility]::HtmlEncode([string]$Value)
}
function Format-Value([object]$Value) {
    if ($null -eq $Value -or $Value -is [DBNull]) { return '' }
    if ($Value -is [datetime]) { return $Value.ToString('yyyy-MM-dd HH:mm') }
    if ($Value -is [timespan]) { return $Value.ToString('hh\:mm') }
    if ($Value -is [bool]) { if ($Value) { return 'Yes' } else { return 'No' } }
    return [string]$Value
}
function Input-Value([object]$Value, [string]$Type) {
    if ($null -eq $Value -or $Value -is [DBNull]) { return '' }
    if ($Type -eq 'date' -and $Value -is [datetime]) { return $Value.ToString('yyyy-MM-dd') }
    if (($Type -eq 'datetime' -or $Type -eq 'datetime2' -or $Type -eq 'smalldatetime') -and $Value -is [datetime]) {
        return $Value.ToString('yyyy-MM-ddTHH:mm')
    }
    if ($Type -eq 'time' -and $Value -is [timespan]) { return $Value.ToString('hh\:mm') }
    return [string]$Value
}
function Input-Type([string]$Type) {
    switch ($Type) {
        'date' { return 'date' }
        'time' { return 'time' }
        'datetime' { return 'datetime-local' }
        'datetime2' { return 'datetime-local' }
        'smalldatetime' { return 'datetime-local' }
        'int' { return 'number' }
        'bigint' { return 'number' }
        'smallint' { return 'number' }
        'tinyint' { return 'number' }
        'decimal' { return 'number' }
        'numeric' { return 'number' }
        'money' { return 'number' }
        'float' { return 'number' }
        'real' { return 'number' }
        default { return 'text' }
    }
}
function Convert-Value([string]$Raw, $Col) {
    if ($Col.Type -eq 'bit') {
        if ($Raw -eq '1' -or $Raw -eq 'true' -or $Raw -eq 'on') { return $true } else { return $false }
    }
    if ($null -eq $Raw -or $Raw.Trim() -eq '') { return $null }
    $v = $Raw.Trim()
    switch ($Col.Type) {
        'int'      { return [int]$v }
        'bigint'   { return [long]$v }
        'smallint' { return [int16]$v }
        'tinyint'  { return [byte]$v }
        'decimal'  { return [decimal]::Parse($v, [System.Globalization.CultureInfo]::InvariantCulture) }
        'numeric'  { return [decimal]::Parse($v, [System.Globalization.CultureInfo]::InvariantCulture) }
        'money'    { return [decimal]::Parse($v, [System.Globalization.CultureInfo]::InvariantCulture) }
        'float'    { return [double]::Parse($v, [System.Globalization.CultureInfo]::InvariantCulture) }
        'real'     { return [single]::Parse($v, [System.Globalization.CultureInfo]::InvariantCulture) }
        'date'     { return [datetime]::Parse($v) }
        'datetime' { return [datetime]::Parse($v) }
        'datetime2' { return [datetime]::Parse($v) }
        'smalldatetime' { return [datetime]::Parse($v) }
        'time'     { return [timespan]::Parse($v) }
        default    { return $v }
    }
}

$script:Css = @'
<style>
 *{box-sizing:border-box}
 body{font-family:'Segoe UI',Arial,sans-serif;margin:0;background:#0f0c1a;color:#f5f1ff}
 header{background:linear-gradient(120deg,#2b0a3d 0%,#7a1030 55%,#c2183f 100%);padding:26px 32px;box-shadow:0 4px 24px rgba(0,0,0,.45)}
 header h1{margin:0;font-size:30px;letter-spacing:.5px;color:#ffd166;text-shadow:0 2px 10px rgba(0,0,0,.4)}
 header p{margin:6px 0 0;color:#f3e4ff;font-size:15px}
 header a{color:#ffd166;font-weight:600;text-decoration:none}
 header a:hover{text-decoration:underline}
 main{padding:28px 32px;max-width:1200px;margin:auto}
 h2{color:#ffd166;font-size:24px;margin:0 0 6px}
 .sub{color:#cbbde6;margin:0 0 20px}
 a{color:#ffd166}
 .cards{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:16px}
 .card{background:linear-gradient(160deg,#241a3d,#1a1230);border:1px solid #4a3670;border-radius:16px;
       padding:20px;text-decoration:none;color:#f5f1ff;transition:transform .15s,border-color .15s,box-shadow .15s}
 .card:hover{transform:translateY(-3px);border-color:#ffd166;box-shadow:0 10px 26px rgba(194,24,63,.35)}
 .card b{font-size:19px;color:#ffd166;display:block;margin-bottom:6px}
 .card .count{font-size:30px;font-weight:700;color:#fff}
 .card .open{color:#ff8fab;font-weight:600}
 .toolbar{display:flex;gap:10px;flex-wrap:wrap;align-items:center;margin:16px 0}
 .toolbar form{display:flex;gap:8px;flex:1;min-width:260px}
 .toolbar input{flex:1}
 .wrap{overflow-x:auto;border-radius:14px;border:1px solid #4a3670;box-shadow:0 8px 30px rgba(0,0,0,.35)}
 table{border-collapse:collapse;width:100%;background:#1a1230;font-size:14px}
 th,td{padding:10px 12px;text-align:left;vertical-align:top;white-space:nowrap}
 th{background:linear-gradient(90deg,#3b0f2e,#7a1030);color:#ffd166;font-size:13px;letter-spacing:.4px;text-transform:uppercase}
 tbody tr:nth-child(even){background:#211738}
 tbody tr:hover{background:#2c1e4d}
 td{border-top:1px solid #37265c}
 .btn{display:inline-block;background:linear-gradient(90deg,#c2183f,#e5386b);color:#fff;border:0;border-radius:10px;
      padding:10px 18px;text-decoration:none;cursor:pointer;font-size:14px;font-weight:600;
      box-shadow:0 4px 14px rgba(194,24,63,.4);transition:transform .12s,box-shadow .12s}
 .btn:hover{transform:translateY(-1px);box-shadow:0 7px 20px rgba(194,24,63,.55)}
 .btn.alt{background:linear-gradient(90deg,#453763,#5b4a8a);box-shadow:0 4px 14px rgba(69,55,99,.5)}
 .btn.small{padding:6px 12px;font-size:13px;border-radius:8px}
 input,select{background:#14101d;color:#fff;border:1px solid #4a3670;border-radius:10px;padding:10px 12px;font-size:14px}
 input:focus,select:focus{outline:none;border-color:#ffd166;box-shadow:0 0 0 3px rgba(255,209,102,.25)}
 form.box{background:linear-gradient(160deg,#241a3d,#1a1230);border:1px solid #4a3670;border-radius:16px;
          padding:24px;max-width:580px;box-shadow:0 10px 30px rgba(0,0,0,.4)}
 form.box input[type=text],form.box input[type=number],form.box input[type=date],
 form.box input[type=time],form.box input[type=datetime-local]{width:100%}
 label{display:block;margin:16px 0 6px;color:#ffd166;font-weight:600;font-size:14px}
 .hint{color:#a793cc;font-size:12px;margin-top:4px}
 .err{background:#5c1020;border:1px solid #e5386b;border-radius:12px;padding:16px}
 form.inline{display:inline}
 .actions{white-space:nowrap}
</style>
'@

function Page([string]$Title, [string]$Body) {
    return "<!DOCTYPE html><html><head><meta charset='utf-8'><title>$Title</title>$script:Css</head>" +
           "<body><header><h1>Movie Theater Management System</h1>" +
           "<p>SQL Server (LocalDB) database: MovieTheaterDB &nbsp;|&nbsp; <a href='/'>Home</a></p></header>" +
           "<main>$Body</main></body></html>"
}

function Home-Page {
    $cards = ''
    foreach ($t in Get-Tables) {
        $dt = Invoke-Query ("SELECT COUNT(*) AS n FROM dbo." + (Q $t)) $null
        $n = $dt.Rows[0]['n']
        $enc = [System.Uri]::EscapeDataString($t)
        $cards += "<a class='card' href='/table?name=$enc'><b>$(HtmlEnc $t)</b><span class='count'>$n</span> records<br><span class='open'>Open CRUD &rarr;</span></a>"
    }
    return Page 'Movie Theater - Home' "<h2>Database Tables</h2><p class='sub'>Select a table to Create, Read, Update and Delete records.</p><div class='cards'>$cards</div>"
}

function Table-Page([string]$Table, [string]$Search) {
    $cols = Get-Columns $Table
    if ($cols.Count -eq 0) { throw "Table not found: $Table" }
    $pk = $cols | Where-Object { $_.IsPk } | Select-Object -First 1
    $params = @{}
    $where = ''
    if ($Search -and $Search.Trim() -ne '') {
        $parts = @()
        foreach ($c in $cols) { $parts += "CAST($(Q $c.Name) AS NVARCHAR(MAX)) LIKE @q" }
        $where = ' WHERE ' + ($parts -join ' OR ')
        $params['q'] = '%' + $Search.Trim() + '%'
    }
    $order = ''
    if ($pk) { $order = " ORDER BY $(Q $pk.Name)" }
    $dt = Invoke-Query ("SELECT TOP 200 * FROM dbo." + (Q $Table) + $where + $order) $params
    $enc = [System.Uri]::EscapeDataString($Table)

    $body = "<h2>Table: $(HtmlEnc $Table)</h2>"
    $body += "<div class='toolbar'><a class='btn' href='/add?name=$enc'>+ Add New Record</a>" +
             "<a class='btn alt' href='/'>&larr; All Tables</a>" +
             "<form method='get' action='/table'><input type='hidden' name='name' value='$(HtmlEnc $Table)'>" +
             "<input name='q' value='$(HtmlEnc $Search)' placeholder='Search records...'> <button class='btn alt' type='submit'>Search</button></form></div>"

    $body += "<div class='wrap'><table><thead><tr>"
    foreach ($c in $cols) { $body += "<th>$(HtmlEnc $c.Name)</th>" }
    if ($pk) { $body += '<th>Actions</th>' }
    $body += '</tr></thead><tbody>'
    foreach ($row in $dt.Rows) {
        $body += '<tr>'
        foreach ($c in $cols) { $body += "<td>$(HtmlEnc (Format-Value $row[$c.Name]))</td>" }
        if ($pk) {
            $pkVal = [System.Uri]::EscapeDataString([string]$row[$pk.Name])
            $body += "<td class='actions'><a class='btn small alt' href='/edit?name=$enc&pk=$pkVal'>Edit</a> " +
                     "<form class='inline' method='post' action='/delete' onsubmit=`"return confirm('Delete this record?')`">" +
                     "<input type='hidden' name='name' value='$(HtmlEnc $Table)'>" +
                     "<input type='hidden' name='pk' value='$(HtmlEnc $row[$pk.Name])'>" +
                     "<button class='btn small' type='submit'>Delete</button></form></td>"
        }
        $body += '</tr>'
    }
    $body += '</tbody></table></div>'
    return Page "Table $Table" $body
}


function Get-ForeignKeys([string]$Table) {
    $sql = @"
SELECT c.name AS col_name, rt.name AS ref_table, rc.name AS ref_col
FROM sys.foreign_key_columns fkc
JOIN sys.columns c  ON c.object_id = fkc.parent_object_id AND c.column_id = fkc.parent_column_id
JOIN sys.tables rt  ON rt.object_id = fkc.referenced_object_id
JOIN sys.columns rc ON rc.object_id = fkc.referenced_object_id AND rc.column_id = fkc.referenced_column_id
WHERE fkc.parent_object_id = OBJECT_ID(@t)
"@
    $dt = Invoke-Query $sql @{ t = "dbo.$Table" }
    $map = @{}
    foreach ($r in $dt.Rows) { $map[[string]$r['col_name']] = @([string]$r['ref_table'], [string]$r['ref_col']) }
    return $map
}

$script:Presets = @{
    'genre'          = @('Action','Adventure','Animation','Comedy','Crime','Documentary','Drama','Horror','Romance','Sci-Fi','Thriller')
    'rating'         = @('G','PG','PG-13','R','U','U/A')
    'language'       = @('English','Urdu','Punjabi','Hindi','Arabic')
    'role'           = @('Admin','Staff','Customer')
    'booking_status' = @('Confirmed','Pending','Cancelled')
    'status'         = @('Paid','Pending','Refunded','Confirmed','Cancelled')
    'payment_method' = @('Cash','Card','Online')
    'screen_type'    = @('2D','3D','IMAX','Gold Class')
    'seat_type'      = @('Standard','Premium','VIP','Recliner')
    'category'       = @('Popcorn','Drinks','Snacks','Combos')
    'address'        = @('Lahore','Karachi','Islamabad','Faisalabad','Multan','Rawalpindi','Peshawar','Quetta')
}

function Get-Suggestions([string]$Table, $Col, $Fks) {
    # Returns list of @{Value; Label} for a dropdown-with-free-entry (datalist).
    $options = @()
    $seen = @{}
    if ($Fks.ContainsKey($Col.Name)) {
        $refTable = $Fks[$Col.Name][0]; $refCol = $Fks[$Col.Name][1]
        $refCols = Get-Columns $refTable
        $labelCol = $refCol
        foreach ($rc in $refCols) { if ($rc.Name -ne $refCol) { $labelCol = $rc.Name; break } }
        $dt = Invoke-Query ("SELECT TOP 200 $(Q $refCol) AS v, $(Q $labelCol) AS l FROM dbo." + (Q $refTable) + " ORDER BY $(Q $refCol)") $null
        foreach ($r in $dt.Rows) {
            $options += @{ Value = [string]$r['v']; Label = "$($r['v']) - $($r['l'])" }
        }
        return $options
    }
    $key = $Col.Name.ToLower()
    if ($script:Presets.ContainsKey($key)) {
        foreach ($v in $script:Presets[$key]) { $options += @{ Value = $v; Label = $v }; $seen[$v] = $true }
    }
    if ($Col.Type -in @('nvarchar','varchar','nchar','char') -and $key -notmatch 'password|email|phone') {
        try {
            $dt = Invoke-Query ("SELECT DISTINCT TOP 50 $(Q $Col.Name) AS v FROM dbo." + (Q $Table) +
                                " WHERE $(Q $Col.Name) IS NOT NULL ORDER BY $(Q $Col.Name)") $null
            foreach ($r in $dt.Rows) {
                $v = [string]$r['v']
                if ($v -ne '' -and -not $seen.ContainsKey($v)) { $options += @{ Value = $v; Label = $v }; $seen[$v] = $true }
            }
        } catch { }
    }
    return $options
}

function Form-Page([string]$Table, $Row, [string]$PkRaw) {
    $cols = Get-Columns $Table
    $isEdit = ($null -ne $Row)
    $title = if ($isEdit) { "Edit Record - $Table" } else { "Add New Record - $Table" }
    $action = if ($isEdit) { '/edit' } else { '/add' }
    $body = "<h2>$(HtmlEnc $title)</h2><p class='sub'>Choose from the dropdown suggestions, or type your own value.</p><form class='box' method='post' action='$action'>"
    $fks = Get-ForeignKeys $Table
    $body += "<input type='hidden' name='__table' value='$(HtmlEnc $Table)'>"
    if ($isEdit) { $body += "<input type='hidden' name='__pk' value='$(HtmlEnc $PkRaw)'>" }
    foreach ($c in $cols) {
        if ($c.IsIdentity) {
            if ($isEdit) { $body += "<label>$(HtmlEnc $c.Name) (auto ID)</label><input value='$(HtmlEnc $Row[$c.Name])' disabled>" }
            continue
        }
        $val = ''
        if ($isEdit) { $val = Input-Value $Row[$c.Name] $c.Type }
        $req = ''
        if (-not $c.IsNullable -and $c.Type -ne 'bit') { $req = ' required' }
        $body += "<label>$(HtmlEnc $c.Name)</label>"
        if ($c.Type -eq 'bit') {
            $checked = ''
            if ($isEdit -and $Row[$c.Name] -eq $true) { $checked = ' checked' }
            if (-not $isEdit) { $checked = ' checked' }
            $body += "<input type='checkbox' name='$(HtmlEnc $c.Name)' value='1'$checked> Yes"
        } else {
            $suggestions = @(Get-Suggestions $Table $c $fks)
            if ($suggestions.Count -gt 0) {
                $listId = 'dl-' + ($c.Name -replace '[^A-Za-z0-9]', '-')
                $body += "<input type='text' list='$listId' name='$(HtmlEnc $c.Name)' value='$(HtmlEnc $val)' placeholder='Select or type your own...'$req>"
                $body += "<datalist id='$listId'>"
                foreach ($o in $suggestions) {
                    $body += "<option value='$(HtmlEnc $o.Value)' label='$(HtmlEnc $o.Label)'></option>"
                }
                $body += '</datalist>'
            } else {
                $step = ''
                if ((Input-Type $c.Type) -eq 'number') { $step = " step='any'" }
                $body += "<input type='$(Input-Type $c.Type)'$step name='$(HtmlEnc $c.Name)' value='$(HtmlEnc $val)'$req>"
            }
        }
    }
    $enc = [System.Uri]::EscapeDataString($Table)
    $body += "<br><br><button class='btn' type='submit'>Save Record</button> " +
             "<a class='btn alt' href='/table?name=$enc'>Cancel</a></form>"
    return Page $title $body
}

function Save-Record([hashtable]$Form, [bool]$IsEdit) {
    $table = $Form['__table']
    $cols = Get-Columns $table
    if ($cols.Count -eq 0) { throw "Table not found: $table" }
    $pk = $cols | Where-Object { $_.IsPk } | Select-Object -First 1
    $editable = @($cols | Where-Object { -not $_.IsIdentity })
    $params = @{}
    $i = 0
    foreach ($c in $editable) {
        $params["p$i"] = Convert-Value $Form[$c.Name] $c
        $i++
    }
    if ($IsEdit) {
        if (-not $pk) { throw 'This table has no primary key.' }
        $sets = @()
        for ($j = 0; $j -lt $editable.Count; $j++) { $sets += "$(Q $editable[$j].Name) = @p$j" }
        $params['pkold'] = Convert-Value $Form['__pk'] $pk
        $sql = "UPDATE dbo.$(Q $table) SET " + ($sets -join ', ') + " WHERE $(Q $pk.Name) = @pkold"
        [void](Invoke-NonQuery $sql $params)
    } else {
        $names = @(); $vals = @()
        for ($j = 0; $j -lt $editable.Count; $j++) { $names += Q $editable[$j].Name; $vals += "@p$j" }
        $sql = "INSERT INTO dbo.$(Q $table) (" + ($names -join ', ') + ") VALUES (" + ($vals -join ', ') + ")"
        [void](Invoke-NonQuery $sql $params)
    }
    return $table
}

function Parse-Form([string]$Body) {
    $form = @{}
    if (-not $Body) { return $form }
    foreach ($pair in $Body.Split('&')) {
        if ($pair -eq '') { continue }
        $kv = $pair.Split('=', 2)
        $key = [System.Uri]::UnescapeDataString($kv[0].Replace('+', ' '))
        $val = ''
        if ($kv.Count -gt 1) { $val = [System.Uri]::UnescapeDataString($kv[1].Replace('+', ' ')) }
        $form[$key] = $val
    }
    return $form
}

# ---------------- 2) WEB PAGE ----------------
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add('http://127.0.0.1:5000/')
try {
    $listener.Start()
} catch {
    Write-Host ''
    Write-Host 'The web page is already running at http://127.0.0.1:5000'
    Write-Host 'Please use the already open web page, or close the previous window and run again.'
    Start-Process 'http://127.0.0.1:5000'
    return
}
Write-Host 'Step 2: Opening web page: http://127.0.0.1:5000'
Write-Host 'Press Ctrl+C in this window when you are done.'
Write-Host 'Do not close this window, the web page runs from here.'
Start-Process 'http://127.0.0.1:5000'

while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response
    try {
        $path = $req.Url.AbsolutePath
        $query = Parse-Form $req.Url.Query.TrimStart('?')
        $html = $null
        $redirect = $null

        if ($req.HttpMethod -eq 'POST') {
            $reader = New-Object System.IO.StreamReader($req.InputStream, $req.ContentEncoding)
            $form = Parse-Form $reader.ReadToEnd()
            $reader.Close()
            if ($path -eq '/add') {
                $t = Save-Record $form $false
                $redirect = '/table?name=' + [System.Uri]::EscapeDataString($t)
            } elseif ($path -eq '/edit') {
                $t = Save-Record $form $true
                $redirect = '/table?name=' + [System.Uri]::EscapeDataString($t)
            } elseif ($path -eq '/delete') {
                $table = $form['name']
                $cols = Get-Columns $table
                $pk = $cols | Where-Object { $_.IsPk } | Select-Object -First 1
                if (-not $pk) { throw 'This table has no primary key.' }
                $sql = "DELETE FROM dbo.$(Q $table) WHERE $(Q $pk.Name) = @pk"
                [void](Invoke-NonQuery $sql @{ pk = (Convert-Value $form['pk'] $pk) })
                $redirect = '/table?name=' + [System.Uri]::EscapeDataString($table)
            } else {
                $html = Page 'Not found' '<p>Page not found.</p>'
            }
        } else {
            if ($path -eq '/' -or $path -eq '') {
                $html = Home-Page
            } elseif ($path -eq '/table') {
                $html = Table-Page $query['name'] $query['q']
            } elseif ($path -eq '/add') {
                $html = Form-Page $query['name'] $null $null
            } elseif ($path -eq '/edit') {
                $table = $query['name']
                $cols = Get-Columns $table
                $pk = $cols | Where-Object { $_.IsPk } | Select-Object -First 1
                $dt = Invoke-Query ("SELECT * FROM dbo.$(Q $table) WHERE $(Q $pk.Name) = @pk") @{ pk = (Convert-Value $query['pk'] $pk) }
                if ($dt.Rows.Count -eq 0) { throw 'Record not found.' }
                $html = Form-Page $table $dt.Rows[0] $query['pk']
            } else {
                $html = Page 'Not found' '<p>Page not found.</p>'
            }
        }

        if ($redirect) {
            $res.StatusCode = 303
            $res.RedirectLocation = $redirect
            $res.Close()
        } else {
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($html)
            $res.ContentType = 'text/html; charset=utf-8'
            $res.ContentLength64 = $bytes.Length
            $res.OutputStream.Write($bytes, 0, $bytes.Length)
            $res.Close()
        }
    } catch {
        try {
            $msg = HtmlEnc $_.Exception.Message
            $html = Page 'Error' "<div class='err'><h2>Operation could not be completed</h2><p>$msg</p><p>This usually happens when the record is linked to another table (foreign key), or a required field was left empty. <a href='/'>Return to Home</a></p></div>"
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($html)
            $res.ContentType = 'text/html; charset=utf-8'
            $res.ContentLength64 = $bytes.Length
            $res.OutputStream.Write($bytes, 0, $bytes.Length)
            $res.Close()
        } catch { }
    }
}
