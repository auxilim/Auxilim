# ⚙️ Auxilim Node

**Auxilim Node** est un logiciel d’automatisation conçu pour **rechercher et postuler automatiquement à des offres d’emploi** sur différents *job boards* (plateformes d’emploi).

Grâce à lui, vous pouvez créer des profils de recherche personnalisés (poste, lieu, mots-clés, etc.) et y associer un CV.  
Une fois configuré, le système peut exécuter des **tâches automatiques** pour postuler sans intervention manuelle.

---

## 🌍 Compatibilité

Auxilim Node est disponible sur :
- 🪟 **Windows 10 / 11**
- 🐧 **Linux (Ubuntu, Debian, CentOS...)**


Les deux environnements prennent en charge toutes les fonctionnalités du logiciel (CLI, automatisation, logging, etc.).

---

## 🚀 Fonctionnalités principales

- 🔍 Recherche automatisée d’offres d’emploi sur plusieurs plateformes  
- 👤 Profils de recherche configurables (poste, lieu, mots-clés…)  
- 🤖 Postulation automatique et suivi intelligent  
- 💻 Interface en **ligne de commande (CLI)** et **client graphique**  
- 🔌 Extensible via des modules — actuellement, le module **LinkedIn** est supporté  

---

## ⚙️ Installation

Assurez-vous d’avoir installé **Python ≥ 3.10** et **Poetry**.


``` bash
poetry install 
```



## ⚙️ Utilisation


Charge les informations du profil utilisateur
```bash
    auxilim user_info
```

Met en place les profils de recherche pour l’automatisation
```bash
auxilim search_profile
```

Lance une recherche avec les paramètres fournis
```bash
auxilim search <options>
```

Lance l’automatisation de candidature
```bash
auxilim apply <options>
```

Affiche l’aide générale
```bash
auxilim --help
```

Affiche la version installée
```bash
auxilim --version
```

Gère la configuration de l’application
```bash
auxilim config
```

Met à jour l’application vers la dernière version disponible
```bash
auxilim update
```

Gère les tâches planifiées Windows
```bash
auxilim scheduled_task
```

Affiche l’aide spécifique à la commande search
```bash
auxilim search --help
```

Affiche l’aide spécifique à la commande apply
```bash
auxilim apply --help
```
## Contact
Pour toutes questions ou bugs, vous pouvez soit envoyé un ticket via le client ou directement par mail à contact@auxilim.fr

## Equipe de dev
Tu as des compétences en dévelopement ou en système? Ou plus simplement tu voudrais rejoindre la communauté Auxilim, rejoins notre discord

https://discord.gg/vCkCky39