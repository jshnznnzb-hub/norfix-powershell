# NORFIX licensing client — PowerShell module for the /api/client protocol.

function Get-NorfixHwid {
    $raw = "$env:COMPUTERNAME:$env:USERNAME:$(Get-CimInstance Win32_ComputerSystemProduct -ErrorAction SilentlyContinue | Select-Object -ExpandProperty UUID -ErrorAction SilentlyContinue)"
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($raw)))).Replace('-', '').ToLower()
    } finally {
        $sha.Dispose()
    }
}

class NorfixClient {
    [string]$BaseUrl
    [string]$AppName
    [string]$OwnerId
    [string]$Secret
    [string]$Version
    [string]$Hwid
    [string]$SessionUser
    [string]$SessionKey

    NorfixClient([string]$baseUrl, [string]$appName, [string]$ownerId, [string]$secret, [string]$version) {
        $this.BaseUrl = $baseUrl.TrimEnd('/')
        $this.AppName = $appName
        $this.OwnerId = $ownerId
        $this.Secret = $secret
        $this.Version = $version
        $this.Hwid = Get-NorfixHwid
        $this.SessionUser = ''
        $this.SessionKey = ''
    }

    [pscustomobject] Post([string]$path, [hashtable]$fields) {
        $body = @{
            owner_id = $this.OwnerId
            secret   = $this.Secret
            app_name = $this.AppName
            version  = $this.Version
            hwid     = $this.Hwid
        }
        foreach ($k in $fields.Keys) { if ($null -ne $fields[$k] -and $fields[$k] -ne '') { $body[$k] = $fields[$k] } }
        try {
            return Invoke-RestMethod -Uri "$($this.BaseUrl)$path" -Method Post `
                -ContentType 'application/json' -Body ($body | ConvertTo-Json -Compress) -TimeoutSec 15
        } catch {
            $status = 0
            $message = $_.Exception.Message
            if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
            try {
                $detail = ($_.ErrorDetails.Message | ConvertFrom-Json).detail
                if ($detail -is [string]) { $message = $detail }
                elseif ($detail) { $message = ($detail | ConvertTo-Json -Compress) }
            } catch {}
            throw [System.Exception]::new("HTTP $status`: $message")
        }
    }

    [pscustomobject] Handshake() { return $this.Post('/api/client/handshake', @{}) }

    [pscustomobject] LicenseLogin([string]$licenseKey) {
        $data = $this.Post('/api/client/login', @{ license_key = $licenseKey })
        $this.SessionKey = $licenseKey
        $this.SessionUser = $data.user.username
        return $data
    }

    [pscustomobject] Login([string]$username, [string]$password) {
        $data = $this.Post('/api/client/login', @{ username = $username; password = $password })
        $this.SessionUser = $username
        return $data
    }

    [pscustomobject] Register([string]$username, [string]$password, [string]$licenseKey) {
        return $this.Post('/api/client/register', @{ username = $username; password = $password; license_key = $licenseKey })
    }

    [pscustomobject] SessionCheck() {
        if (-not $this.SessionUser -and -not $this.SessionKey) { throw "No active session - log in first." }
        return $this.Post('/api/client/session-check', @{ username = $this.SessionUser; license_key = $this.SessionKey })
    }

    [pscustomobject] Log([string]$message) {
        return $this.Post('/api/client/log', @{ message = $message; username = $this.SessionUser; license_key = $this.SessionKey })
    }

    [pscustomobject] TamperAlert([string]$threatTool, [string]$details) {
        $who = $this.SessionUser; if (-not $who) { $who = $this.SessionKey }
        return $this.Post('/api/client/tamper-alert', @{ threat_tool = $threatTool; details = $details; username_or_key = $who })
    }
}

