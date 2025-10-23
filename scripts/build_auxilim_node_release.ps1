
pyinstaller "lib\launcher.spec" -y
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "Installation\AuxilimNodeCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' dist\AuxilimNode.exe
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "Installation\AuxilimNodeCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' dist\newRelease.exe
Copy-Item "dist\AuxilimNode.exe" -Destination "Installation"
Remove-Item "dist" -force -Confirm:$false -Recurse
Remove-Item "build" -force -Confirm:$false -Recurse

if (!(Test-Path "Installation\windows_client_data")) { New-Item -ItemType Directory -Path "Installation\windows_client_data" }
Copy-Item "..\..\StudioProjects\auxilim_client\build\windows\x64\runner\Release\*" -Destination "Installation\windows_client_data" -Recurse -force -Confirm:$false

iscc Installation\auxilim_node_inno_setup.iss
Signtool sign /a /tr http://timestamp.digicert.com /td SHA256 /fd SHA256 /f "Installation\AuxilimNodeInstallerCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Node WindowsCert' Installation\output\AuxilimNodeInstaller.exe
