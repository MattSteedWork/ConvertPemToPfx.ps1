# Convert-PemToPfx.ps1

param (
    [string]$PemFile = "C:\Path\To\administrator.pem",
    [string]$OutPfx = "C:\Path\To\administrator.pfx",
    [string]$PfxPassword = ""
)

# Read the full PEM content
$pemContent = Get-Content $PemFile -Raw

# Extract the certificate block
$certMatch = [regex]::Match($pemContent, '-----BEGIN CERTIFICATE-----(.*?)-----END CERTIFICATE-----', 'Singleline')
if (!$certMatch.Success) {
    Write-Error "❌ Could not find certificate block in PEM."
    exit
}
$certBase64 = $certMatch.Groups[1].Value -replace '\s+', ''
$certBytes = [Convert]::FromBase64String($certBase64)
$certificate = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 -ArgumentList $certBytes

# Extract the private key block
$keyMatch = [regex]::Match($pemContent, '-----BEGIN PRIVATE KEY-----(.*?)-----END PRIVATE KEY-----', 'Singleline')
if (!$keyMatch.Success) {
    Write-Error "❌ Could not find private key block in PEM."
    exit
}
$keyBase64 = $keyMatch.Groups[1].Value -replace '\s+', ''
$keyBytes = [Convert]::FromBase64String($keyBase64)

# Import the private key using CNG (requires Win10+)
$privateKey = [System.Security.Cryptography.RSA]::Create()
$privateKey.ImportPkcs8PrivateKey($keyBytes, [ref]0)

# Attach the private key to the cert
$certificate = $certificate.CopyWithPrivateKey($privateKey)

# Export to PFX
$pfxBytes = $certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $PfxPassword)
[IO.File]::WriteAllBytes($OutPfx, $pfxBytes)

Write-Host "`n✅ Exported to PFX successfully:`n$OutPfx" -ForegroundColor Green
