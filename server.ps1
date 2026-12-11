$root = $PSScriptRoot
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://localhost:3001/")
$listener.Start()
Write-Host "PortuguesApp server running on http://localhost:3001/"
while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response
    $path = $req.Url.LocalPath.TrimStart('/')
    if ($path -eq '') { $path = 'index.html' }
    $file = Join-Path $root $path
    if (Test-Path $file -PathType Leaf) {
        $bytes = [System.IO.File]::ReadAllBytes($file)
        $res.ContentLength64 = $bytes.Length
        if ($path -match '\.css$')      { $res.ContentType = 'text/css; charset=utf-8' }
        elseif ($path -match '\.js$')   { $res.ContentType = 'application/javascript; charset=utf-8' }
        elseif ($path -match '\.json$') { $res.ContentType = 'application/json; charset=utf-8' }
        elseif ($path -match '\.svg$')  { $res.ContentType = 'image/svg+xml' }
        elseif ($path -match '\.png$')  { $res.ContentType = 'image/png' }
        else                            { $res.ContentType = 'text/html; charset=utf-8' }
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
    } else {
        $res.StatusCode = 404
    }
    $res.Close()
}
