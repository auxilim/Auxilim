# ==============================
# Auxilim Windows Builder Setup
# This code must be run on a small headless vm on windows to build the windows version of the app
# ==============================

$sshHost = "monserveur.exemple.com"
$sshUser = "builder"
$sshPassword = "password"

# Demande le mot de passe de manière sécurisée
$cred = Get-Credential -UserName $sshUser -Message $sshPassword

# Crée une session SSH PowerShell
$session = New-PSSession -HostName $sshHost -Credential $cred

# Entre dans la session distante
Enter-PSSession -Session $session

Set-ExecutionPolicy Bypass -Scope Process -Force

Write-Host "Installing Chocolatey..."
if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
    [System.Net.ServicePointManager]::SecurityProtocol = 3072
    iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
}

choco feature enable -n allowGlobalConfirmation

# ------------------------------
# Core tools
# ------------------------------
choco install git
choco install 7zip
choco install wget
choco install curl
choco install gh
choco install python --version=3.12.3
choco install nodejs-lts
choco install openjdk17

# ------------------------------
# Python build tools
# ------------------------------
python -m pip install --upgrade pip
pip install pyinstaller toml

# ------------------------------
# Flutter (Windows)
# ------------------------------
Write-Host "Installing Flutter..."
$flutterDir = "C:\flutter"
if (!(Test-Path $flutterDir)) {
    git clone https://github.com/flutter/flutter.git -b stable $flutterDir
}

$env:Path += ";$flutterDir\bin"
[Environment]::SetEnvironmentVariable("Path", $env:Path, "Machine")

flutter doctor

# ------------------------------
# Visual Studio Build Tools
# ------------------------------
Write-Host "Installing Visual Studio Build Tools..."
$vsInstaller = "$env:TEMP\vs_buildtools.exe"

Invoke-WebRequest `
  -Uri https://aka.ms/vs/17/release/vs_BuildTools.exe `
  -OutFile $vsInstaller

Start-Process $vsInstaller -ArgumentList `
  '--quiet --wait --norestart --nocache `
   --add Microsoft.VisualStudio.Workload.VCTools `
   --add Microsoft.VisualStudio.Component.Windows10SDK.19041' `
  -NoNewWindow -Wait

# ------------------------------
# Inno Setup
# ------------------------------
choco install innosetup

# ------------------------------
# SignTool (Windows SDK)
# ------------------------------
Write-Host "SignTool installed via Windows SDK"

# ------------------------------
# Vérifications
# ------------------------------
python --version
flutter --version
git --version
iscc /?
signtool /?

Write-Host "✔ Build environment ready"

# Exit ssh session
Exit-PSSession
Remove-PSSession $session