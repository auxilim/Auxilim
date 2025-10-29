# ===============================
# INSTALLATION D'OLLAMA + MISTRAL
# ===============================
# To execute the script
# Set-ExecutionPolicy Bypass -Scope Process -Force
# .\setup_ollama_mistral.ps1

Write-Host "🚀 Installation d'Ollama et du modèle Mistral..."

# 1. Télécharger et installer Ollama
Write-Host "🔧 Téléchargement d'Ollama..."
Invoke-WebRequest https://ollama.com/download/OllamaSetup.exe -OutFile "$env:TEMP\OllamaSetup.exe"
Start-Process "$env:TEMP\OllamaSetup.exe" -Wait

# 2. Démarrer le service Ollama
Write-Host "🟢 Démarrage du service Ollama..."
Start-Service Ollama

# 3. Vérifier que le service écoute sur le port 11434
Write-Host "🔍 Vérification du service..."
Start-Sleep -Seconds 3
if (Test-NetConnection -ComputerName localhost -Port 11434).TcpTestSucceeded {
    Write-Host "✅ Ollama est en ligne sur http://localhost:11434"
} else {
    Write-Host "❌ Ollama n'est pas accessible sur le port 11434. Vérifie le pare-feu ou relance le service."
}

# 4. Télécharger le modèle Mistral
Write-Host "⬇️ Téléchargement du modèle mistral:7b-instruct-q4_K_M..."
ollama pull mistral:7b-instruct-q4_K_M

# 5. Test rapide
Write-Host "🧠 Test du modèle..."
ollama run mistral:7b-instruct-q4_K_M "Dis bonjour depuis Windows !"

Write-Host "🎉 Installation complète ! Ollama écoute sur http://localhost:11434"

