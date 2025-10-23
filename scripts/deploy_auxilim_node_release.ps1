# This script will send the release to the server and change the latest version

# Insttaling the required extension
Install-Module -Name PSToml -Scope CurrentUser

# Define the version from the pyproject.toml file
$file = Get-Content pyproject.toml
$obj = ConvertFrom-Toml $file
$release_version = $obj.project.version

$experimental_version = $true
$stable_version = $true
$auxilim_url = "auxilim.fr"
$ssh_login = "adm_auxilim"

# Creating the folder
ssh -o StrictHostKeyChecking=no -i Certificats\ssh_auxilim_private $ssh_login@$auxilim_url mkdir /var/lib/auxilim-files/node_packages/$release_version
Write-Host "Succes de la creation du dossier /var/lib/auxilim-files/node_packages/$release_version"

# Copy the node file to the release folder
scp -o StrictHostKeyChecking=no -i Certificats\ssh_auxilim_private Installation\AuxilimNode.exe $ssh_login@${auxilim_url}:/var/lib/auxilim-files/node_packages/$release_version/new_release.exe
Write-Host "Succes de l'envoi de l'executable Installation\AuxilimNode.exe"

# Changing the version in the file
if ($stable_version) {
    ssh -o StrictHostKeyChecking=no -i Certificats\ssh_auxilim_private $ssh_login@$auxilim_url "echo $release_version > /var/lib/auxilim-files/node_packages/stable_version"
    Write-Host "Succes du changement du fichier version stable sur le serveur"
}
if ($experimental_version) {
    ssh -o StrictHostKeyChecking=no -i Certificats\ssh_auxilim_private $ssh_login@$auxilim_url "echo $release_version > /var/lib/auxilim-files/node_packages/experimental_version"
    Write-Host "Succes du changement du fichier version experimentale sur le serveur"
}

# Copy the installer file to the release folder
scp -o StrictHostKeyChecking=no -i Certificats\ssh_auxilim_private Installation\output\AuxilimNodeInstaller.exe $ssh_login@${auxilim_url}:/var/lib/auxilim-files/windows_installer_auxilim/AuxilimNodeInstaller_$release_version.exe
Write-Host "Succes de l'envoi de l'executable output\AuxilimNodeInstaller.exe"