
# Build the node package
pyinstaller "bin\launcher.spec" -y
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "bin\AuxilimNodeCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' dist\AuxilimNode.exe
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "bin\AuxilimNodeCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' dist\newRelease.exe
Copy-Item "dist\AuxilimNode.exe" -Destination "bin"
Remove-Item "dist" -force -Confirm:$false -Recurse
Remove-Item "build" -force -Confirm:$false -Recurse

# Build the client
flutter clean
flutter build windows client

# Sign the app
#Signtool sign /t http://timestamp.comodoca.com/authenticode /fd sha1 /f "Certificats\AuxilimWindowsClientCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Client Windows Cert' build\windows\x64\runner\Release\auxilim_client.exe

if (!(Test-Path "bin\windows_client_data")) { New-Item -ItemType Directory -Path "bin\windows_client_data" }
Copy-Item "client\build\windows\x64\runner\Release\*" -Destination "bin\windows_client_data" -Recurse -force -Confirm:$false

iscc Installation\auxilim_node_inno_setup.iss
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "bin\AuxilimNodeInstallerCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' Installation\output\AuxilimNodeInstaller.exe
