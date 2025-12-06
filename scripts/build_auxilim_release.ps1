# Note: this script will build the client and the auxilim node exes for windows
# It will use the ressources in the bion folder, and will end up with the folder Release that contains the exes and the libs
# and the folder Installer that will contain the installer exe created by Inno Setup
# This script need to ve started from the root folder with this command: .\scripts\build_auxilim_release.ps

# Create the Release folder if necessary
if (!(Test-Path "bin\Release")) { New-Item -ItemType Directory -Path "bin\Release" }
if (!(Test-Path "bin\Release\client")) { New-Item -ItemType Directory -Path "bin\Release\client" }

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

# Sign the app
#Signtool sign /t http://timestamp.comodoca.com/authenticode /fd sha1 /f "Certificats\AuxilimWindowsClientCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Client Windows Cert' build\windows\x64\runner\Release\auxilim_client.exe
cd ..

# Copying the client file to the client folder
Copy-Item "client\build\windows\x64\runner\Release\*" -Destination "bin\Release\client" -Recurse -force -Confirm:$false

iscc bin\auxilim_node_inno_setup.iss
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "bin\AuxilimNodeInstallerCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' bin\Installer\AuxilimInstaller.exe
