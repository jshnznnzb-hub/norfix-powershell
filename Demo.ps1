# NORFIX demo app — WinForms UI: license login, user login, register, session check.

. "$PSScriptRoot\Norfix.ps1"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

# --- fill these in from your NORFIX dashboard (Apps -> your app) -------------
$BaseUrl = 'http://127.0.0.1:8090'
$AppName = 'DemoApp'
$OwnerId = 'YOUR_OWNER_ID'
$Secret  = 'YOUR_APP_SECRET'
$Ver     = '1.0'
# ----------------------------------------------------------------------------

$script:client = [NorfixClient]::new($BaseUrl, $AppName, $OwnerId, $Secret, $Ver)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'NORFIX - License Demo'
$form.Size = New-Object System.Drawing.Size(580, 500)
$form.StartPosition = 'CenterScreen'

function Add-Field($label, $y, $mask) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $label; $l.Location = "16,$y"; $l.Width = 90
    $t = New-Object System.Windows.Forms.TextBox
    $t.Location = "110,$y"; $t.Width = 320
    if ($mask) { $t.UseSystemPasswordChar = $true }
    $form.Controls.AddRange(@($l, $t))
    return $t
}

$licenseBox = Add-Field 'License key' 20 $false
$userBox    = Add-Field 'Username'    52 $false
$passBox    = Add-Field 'Password'    84 $true

$out = New-Object System.Windows.Forms.TextBox
$out.Multiline = $true; $out.ReadOnly = $true; $out.ScrollBars = 'Vertical'
$out.Location = '16,170'; $out.Size = '530,270'; $out.Font = 'Consolas,9'
$form.Controls.Add($out)

function Write-Out($text) { $out.AppendText("$text`r`n") }

function Invoke-Api($fn) {
    try {
        $data = & $fn
        Write-Out "[ok] $(if ($data.message) { $data.message } else { $data | ConvertTo-Json -Compress })"
        return $data
    } catch {
        Write-Out "[error] $($_.Exception.Message)"
        return $null
    }
}

function Add-Button($label, $x, $y, $fn) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $label; $b.Location = "$x,$y"; $b.Width = 100
    $b.Add_Click($fn)
    $form.Controls.Add($b)
}

Add-Button 'Handshake'    16  124 { Invoke-Api { $script:client.Handshake() } }
Add-Button 'License login' 122 124 { Invoke-Api { $script:client.LicenseLogin($licenseBox.Text.Trim()) } }
Add-Button 'User login'   228 124 { Invoke-Api { $script:client.Login($userBox.Text.Trim(), $passBox.Text) } }
Add-Button 'Register'     334 124 { Invoke-Api { $script:client.Register($userBox.Text.Trim(), $passBox.Text, $licenseBox.Text.Trim()) } }
Add-Button 'Session check' 440 124 { Invoke-Api { $script:client.SessionCheck() } }

Write-Out "HWID: $($script:client.Hwid)"
Write-Out 'Fill in APP_NAME / OWNER_ID / SECRET at the top of Demo.ps1, then Handshake.'

[void]$form.ShowDialog()
