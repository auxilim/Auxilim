#!/bin/bash
# To execute the script
# chmod +x setup_ollama_mistral.sh
# sudo ./setup_ollama_mistral.sh

set -e

echo "🚀 Installation d'Ollama et du modèle Mistral (Linux)"

# 1. Installer Ollama
if ! command -v ollama &> /dev/null; then
  echo "📦 Installation d'Ollama..."
  curl -fsSL https://ollama.com/install.sh | sh
else
  echo "✅ Ollama déjà installé."
fi

# 2. Démarrer le service Ollama
echo "🟢 Démarrage du service Ollama..."
systemctl enable ollama
systemctl start ollama

# 3. Vérifier le service
echo "🔍 Vérification du service..."
sleep 3
if curl -s http://localhost:11434/api/tags >/dev/null; then
  echo "✅ Ollama est en ligne sur http://localhost:11434"
else
  echo "❌ Ollama n'est pas accessible. Vérifie le pare-feu ou systemctl status ollama"
fi

# 4. Télécharger le modèle
echo "⬇️ Téléchargement du modèle mistral:7b-instruct-q4_K_M..."
ollama pull mistral:7b-instruct-q4_K_M

# 5. Test rapide
echo "🧠 Test du modèle..."
ollama run mistral:7b-instruct-q4_K_M "Dis bonjour depuis Linux !"

echo "🎉 Installation complète ! Ollama écoute sur http://localhost:11434"
