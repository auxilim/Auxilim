
# Copy the executable to the default location
$default_location = "$env:USERPROFILE\AppData\Auxilim"
Copy-Item "Installation\AuxilimNode.exe" -Destination $default_location -force -Confirm:$false

# Checking for a syntaxe error in the woob core
#Start-Process -FilePath "C:\Program Files\Git\bin\bash.exe" `
#              -ArgumentList "--login", "-i", ".\scripts\pyflakes.sh" `
#              -NoNewWindow -Wait

# Start the executable
Write-Host "Start the Auxilim exe..."
Start-Process -FilePath "$default_location\AuxilimNode.exe"  -WorkingDirectory "$default_location" -Wait

# Check if there is any error log
if (Select-String -Path "$default_location\auxilim_node.log" -Pattern "ERROR " -Quiet) {
    Write-Host "Une erreur est présente dans les logs"
} else {
    Write-Host "Aucune erreur n'est presente dans les logs"
}