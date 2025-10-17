# ConvertPemToPfx.ps1

param (
    [string]$PemFile = ".\administrator.pem",
    [string]$OutPfx = ".\administrator.pfx",
    [string]$Password = ""
)

# Load PEM content
$pemContent = Get-Content $PemFile -Raw

# Extract certificate
$certMatch = [regex]::Match($pemContent, '-----BEGIN CERTIFICATE-----(.*?)-----END CERTIFICATE-----', 'Singleline')
if (!$certMatch.Success) {
    Write-Error "❌ Could not find certificate block in PEM."
    return
}
$certBytes = [Convert]::FromBase64String($certMatch.Groups[1].Value -replace '\s+', '')
$cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 -ArgumentList $certBytes

# Extract private key
$keyMatch = [regex]::Match($pemContent, '-----BEGIN PRIVATE KEY-----(.*?)-----END PRIVATE KEY-----', 'Singleline')
if (!$keyMatch.Success) {
    Write-Error "❌ Could not find private key block in PEM."
    return
}
$keyBytes = [Convert]::FromBase64String($keyMatch.Groups[1].Value -replace '\s+', '')
$privateKey = [System.Security.Cryptography.RSA]::Create()
$bytesRead = 0
$privateKey.ImportPkcs8PrivateKey($keyBytes, [ref]$bytesRead)

# Combine cert + key
$certWithKey = $cert.CopyWithPrivateKey($privateKey)

# Export to PFX
$pfxBytes = $certWithKey.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $Password)
[System.IO.File]::WriteAllBytes($OutPfx, $pfxBytes)

Write-Host "`n✅ PFX successfully written to: $OutPfx" -ForegroundColor Green
