# norfix-powershell

PowerShell SDK for the NORFIX licensing API (`/api/client/*`). Zero modules —
`Invoke-RestMethod` + .NET only. Works on Windows PowerShell 5.1 and PowerShell 7+.

## Layout

- `Norfix.ps1` — the SDK (`NorfixClient` class, `Get-NorfixHwid`)
- `Demo.ps1` — WinForms demo UI

## Run the demo

1. Edit `Demo.ps1`: set `$BaseUrl`, `$AppName`, `$OwnerId`, `$Secret` from your
   NORFIX dashboard (Apps -> your app).
2. `powershell -ExecutionPolicy Bypass -File Demo.ps1`
3. Click **Handshake**, then **License login** (or **Register** + **User login**),
   then **Session check**.

## Use the SDK

```powershell
. ./Norfix.ps1   # dot-source — makes the NorfixClient class visible

$client = [NorfixClient]::new('https://your-domain', 'MyApp', 'OWNER_ID', 'SECRET', '1.0')
$client.Handshake()
$client.LicenseLogin('NRFX-XXXX-XXXX-XXXX')
$client.SessionCheck()
```

Or rename `Norfix.ps1` to `Norfix.psm1` and load it with `using module`.
