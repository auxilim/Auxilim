flutter clean

# Build the windows app
flutter build windows

# Sign the app
#Signtool sign /t http://timestamp.comodoca.com/authenticode /fd sha1 /f "Certificats\AuxilimWindowsClientCert.pfx" /p 'UGNPf2pwrHKETME' -n 'Sign Auxilim Client Windows Cert' build\windows\x64\runner\Release\auxilim_client.exe

