$ErrorActionPreference = "SilentlyContinue"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location -LiteralPath $root

$runtimeRoot = if ($env:TEMP) { $env:TEMP } else { $root }
$runtimeDir = Join-Path $runtimeRoot "miyu_strawberry_adventure_mobile_web_v1"
New-Item -ItemType Directory -Force -Path $runtimeDir | Out-Null

$urlFile = Join-Path $runtimeDir "game_url.txt"
$errorFile = Join-Path $runtimeDir "startup_error.txt"
$ports = 8808..8817
$indexPath = Join-Path $root "index.html"
$requiredBuild = $null
try {
    $indexHtml = Get-Content -LiteralPath $indexPath -Raw -ErrorAction Stop
    if ($indexHtml -match 'game\.js\?v=[^"''< ]+') {
        $requiredBuild = $Matches[0]
    }
}
catch {
    $requiredBuild = $null
}

function Clear-OldPackageRuntime {
    $oldOut = Join-Path $root "out"
    if (-not (Test-Path -LiteralPath $oldOut)) {
        return
    }

    try {
        $actorSafetyLists = Join-Path $oldOut "chrome_profile\ActorSafetyLists"
        if (Test-Path -LiteralPath $actorSafetyLists) {
            $acl = Get-Acl -LiteralPath $actorSafetyLists -ErrorAction Stop
            $denyRules = @($acl.Access | Where-Object {
                $_.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Deny -and
                ($_.IdentityReference.Value -eq "Everyone" -or $_.IdentityReference.Value -eq "S-1-1-0")
            })
            foreach ($rule in $denyRules) {
                [void]$acl.RemoveAccessRuleSpecific($rule)
            }
            if ($denyRules.Count -gt 0) {
                Set-Acl -LiteralPath $actorSafetyLists -AclObject $acl -ErrorAction Stop
            }
        }

        Get-ChildItem -LiteralPath $oldOut -Force -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
            try { $_.Attributes = [System.IO.FileAttributes]::Normal } catch {}
        }
        [System.IO.Directory]::Delete($oldOut, $true)
    }
    catch {
        $warningFile = Join-Path $runtimeDir "cleanup_warning.txt"
        Set-Content -LiteralPath $warningFile -Encoding UTF8 -Value "Old runtime cleanup was skipped. The game can still start."
    }
}

Clear-OldPackageRuntime

function Get-Text([string]$base64) {
    return [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($base64))
}

function Show-UrlFallback([string]$url) {
    if ($env:MIYU_NO_DIALOG -eq "1") {
        return
    }

    $title = Get-Text "44G/44KG44Gu44GE44Gh44GU5aSn5YaS6Zm6"
    $template = Get-Text "44OW44Op44Km44K244KS6Ieq5YuV44Gn6ZaL44GR44G+44Gb44KT44Gn44GX44Gf44CCDQoNCuOBk+OBrlVSTOOCkuaJi+WLleOBp+mWi+OBhOOBpuOBj+OBoOOBleOBhOOAgg0KezB9DQoNClVSTOOBr+OCr+ODquODg+ODl+ODnOODvOODieOBq+OCs+ODlOODvOOBleOCjOOBpuOBhOOBvuOBmeOAgg=="
    $message = [string]::Format($template, $url)
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show($message, $title, "OK", "Information") | Out-Null
    }
    catch {
        Start-Process -FilePath "notepad.exe" -ArgumentList $urlFile
    }
}

function Open-GameUrl([string]$url) {
    if ($env:MIYU_NO_OPEN -eq "1") {
        return $true
    }

    try {
        # Use the user's default browser. Do not create browser profiles inside the package.
        Start-Process -FilePath $url
        return $true
    }
    catch {}

    try {
        Start-Process -FilePath "rundll32.exe" -ArgumentList @("url.dll,FileProtocolHandler", $url)
        return $true
    }
    catch {}

    try {
        Start-Process -FilePath "explorer.exe" -ArgumentList $url
        return $true
    }
    catch {
        return $false
    }
}

function Publish-GameUrl([string]$url) {
    Set-Content -LiteralPath $urlFile -Encoding ASCII -Value $url
    Set-Clipboard -Value $url

    if (-not (Open-GameUrl $url)) {
        Show-UrlFallback $url
    }
}

function Get-LaunchUrl([string]$url) {
    if ($requiredBuild) {
        return $url + "?build=" + [uri]::EscapeDataString($requiredBuild)
    }
    return $url
}

function Test-GameServer([int]$port) {
    $url = "http://127.0.0.1:$port/"
    try {
        $response = Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 1
        $hasCurrentBuild = if ($requiredBuild) {
            $response.Content.Contains($requiredBuild)
        } else {
            $response.Content -match 'game\.js'
        }
        return $response.StatusCode -eq 200 -and
            $response.Content -match 'miyu-strawberry-adventure-mobile-web-v1' -and
            $hasCurrentBuild -and
            (Test-RangeSupport $url)
    }
    catch {
        return $false
    }
}

function Test-RangeSupport([string]$url) {
    try {
        $request = [System.Net.HttpWebRequest]::Create($url + "assets/audio/bgm.mp3")
        $request.Method = "GET"
        $request.Timeout = 1000
        $request.AddRange(0, 99)
        $response = $request.GetResponse()
        try {
            return [int]$response.StatusCode -eq 206 -and $response.Headers["Content-Range"]
        }
        finally {
            $response.Close()
        }
    }
    catch {
        return $false
    }
}

$python = Get-Command pythonw -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command pyw -ErrorAction SilentlyContinue }
if (-not $python) { $python = Get-Command python -ErrorAction SilentlyContinue }
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }

if (-not $python) {
    Set-Content -LiteralPath $errorFile -Encoding UTF8 -Value (Get-Text "UHl0aG9u44GM6KaL44Gk44GL44KK44G+44Gb44KT44CCUkVBRE1FLm1kIOOBrui1t+WLleaWueazleOCkueiuuiqjeOBl+OBpuOBj+OBoOOBleOBhOOAgg==")
    Start-Process -FilePath "notepad.exe" -ArgumentList $errorFile
    exit 1
}

foreach ($port in $ports) {
    $url = "http://127.0.0.1:$port/"

    if (Test-GameServer $port) {
        Publish-GameUrl (Get-LaunchUrl $url)
        exit 0
    }

    $env:MIYU_RUNTIME_DIR = $runtimeDir
    Start-Process -FilePath $python.Source -ArgumentList @("serve_local.py", [string]$port) -WorkingDirectory $root -WindowStyle Hidden

    for ($i = 0; $i -lt 20; $i++) {
        if (Test-GameServer $port) {
            Publish-GameUrl (Get-LaunchUrl $url)
            exit 0
        }
        Start-Sleep -Milliseconds 250
    }
}

Set-Content -LiteralPath $errorFile -Encoding UTF8 -Value (Get-Text "44Ot44O844Kr44Or44K144O844OQ44O844KS6LW35YuV44Gn44GN44G+44Gb44KT44Gn44GX44Gf44CCJVRFTVAlXG1peXVfc3RyYXdiZXJyeV9hZHZlbnR1cmVfbW9iaWxlX3dlYl92MVxzZXJ2ZXIubG9nIOOCkueiuuiqjeOBl+OBpuOBj+OBoOOBleOBhOOAgg==")
Start-Process -FilePath "notepad.exe" -ArgumentList $errorFile
exit 1
