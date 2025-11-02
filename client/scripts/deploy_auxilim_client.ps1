# This script will send the release to the server and change the latest version

$release_version = "1.1.7"
$auxilim_url = "auxilim.fr"
$ssh_login = "adm_auxilim"

# Creating the folder
ssh -o StrictHostKeyChecking=no -i ..\Certificats\ssh_auxilim_private $ssh_login@$auxilim_url mkdir /var/lib/auxilim-files/client_packages/$release_version
Write-Host "Succes de la creation du dossier /var/lib/auxilim-files/client_packages/$release_version"

# Remove the old archive
Remove-Item ..\output\auxilim_client_release.zip

# Create an archive with the new packages
$compress = @{
    Path = "..\build\windows\x64\runner\Release\*"
    CompressionLevel = "Fastest"
    DestinationPath = "..\output\auxilim_client_release.zip"
}
Compress-Archive @compress

# Copy the file to the release folder
scp -o StrictHostKeyChecking=no -i ..\Certificats\ssh_auxilim_private ..\output\auxilim_client_release.zip $ssh_login@${auxilim_url}:/var/lib/auxilim-files/client_packages/$release_version/auxilim_client_release.zip
Write-Host "Succes de l'envoi du fichier auxilim_client_release.zip"

# Changing the version in the file
ssh -o StrictHostKeyChecking=no -i ..\Certificats\ssh_auxilim_private $ssh_login@$auxilim_url "echo $release_version > /var/lib/auxilim-files/client_packages/version"
Write-Host "Succes du changement du fichier version sur le serveur"