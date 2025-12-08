# Note: this script will build the client and the auxilim node exes for windows
# It will use the ressources in the bion folder, and will end up with the folder Release that contains the exes and the libs
# and the folder Installer that will contain the installer exe created by Inno Setup
# This script need to ve started from the root folder with this command: .\scripts\build_auxilim_release.ps

# -----------------------------
# Configurations à modifier
# -----------------------------
$installerFilePath = "bin\Installer\AuxilimInstaller.exe"
$auxilimNodePath = "bin\Release\AuxilimNode.exe"
$auxilimClientPath = "bin\auxilimClient.zip"
$releaseDescription = "Premiere Release de dev"
$version_path = "bin\Release\VERSION"
$githubRepo = "auxilim/Auxilim"
$gitlabRepo = "auxilim/Auxilim"
# -----------------------------

# Instaling the required extension
Install-Module -Name PSToml -Scope CurrentUser

# Define the version from the pyproject.toml file
$file = Get-Content pyproject.toml
$obj = ConvertFrom-Toml $file
$releaseVersion = $obj.project.version
Write-Host "Release version: $releaseVersion"

# Create the Release folder if necessary
if (!(Test-Path "bin\Release")) { New-Item -ItemType Directory -Path "bin\Release" }
if (!(Test-Path "bin\Release\client")) { New-Item -ItemType Directory -Path "bin\Release\client" }
if (!(Test-Path "bin\Release\logs")) { New-Item -ItemType Directory -Path "bin\Release\logs" }

# Build the node package
pyinstaller "bin\launcher.spec" -y
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "bin\AuxilimNodeCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' dist\AuxilimNode.exe
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "bin\AuxilimNodeCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' dist\newRelease.exe
Copy-Item "dist\AuxilimNode.exe" -Destination "bin\Release"
Remove-Item "dist" -force -Confirm:$false -Recurse
Remove-Item "build" -force -Confirm:$false -Recurse

# Build the client
cd client
flutter clean
flutter build windows
cd ..

# Sign the client app
#Signtool sign /t http://timestamp.comodoca.com/authenticode /fd sha1 /f "Certificats\AuxilimWindowsClientCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Client Windows Cert' build\windows\x64\runner\Release\auxilim_client.exe

# Copying the client file to the client folder
Copy-Item "client\build\windows\x64\runner\Release\*" -Destination "bin\Release\client" -Recurse -force -Confirm:$false

# Create a version file with the right version
$content = @"
[node]
text = $releaseVersion
"@

Set-Content -Path $version_path -Value $content -Encoding UTF8
Write-Host "Success to create the VERSION file"

iscc bin\auxilim_node_inno_setup.iss
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "bin\AuxilimNodeInstallerCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' bin\Installer\AuxilimInstaller.exe

# Create an archive with the new packages
$compress = @{
    Path = "bin\Release\Client\*"
    CompressionLevel = "Fastest"
    DestinationPath = $auxilimClientPath
}
Compress-Archive @compress

# Créer un tag Git
git tag -a $releaseVersion -m "Release $releaseVersion"
git push github $releaseVersion
git push gitlab $releaseVersion
Write-Host "Tag $releaseVersion pushed to Git remotes"

# -----------------------------
# GitHub release
# -----------------------------
Write-Host "Creating GitHub release..."

$files = @(
    $installerFilePath,
    $auxilimNodePath,
    $auxilimClientPath
)

gh release create $releaseVersion $files `
    -t "v$releaseVersion" `
    -n "$releaseDescription" `
    --repo $githubRepo
Write-Host "GitHub release created."

# -----------------------------
# GitLab release
# -----------------------------
<#
# Write-Host "Creating GitLab release..."
# glab syntax: glab release create <tag> --name <title> --description <desc> --assets-link "name=<file>,url=<url>"
# Ici on suppose que le fichier est déjà disponible en ligne ou via raw
# Pour uploader localement, il faut passer par l'API GitLab ou l'interface web
$assetUrl = "https://gitlab.com/$gitlabRepo/-/raw/main/$filename"
$assetArg = "name=$filename,url=$assetUrl"

glab release create $releaseVersion `
    --name "v$releaseVersion" `
    --repo $gitlabRepo

glab release asset upload $releaseVersion $localFilePath `
    --repo $gitlabRepo

Write-Host "GitLab release created."
#>

# Remove the binaries
#Remove-Item $installerFilePath -Force
#Remove-Item "\bin\Release" -Recurse -Force
Remove-Item $version_path -Force
