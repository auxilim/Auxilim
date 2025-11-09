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
Affiche la liste complète des commandes et des options disponibles
```bash
    auxilim --help
```

