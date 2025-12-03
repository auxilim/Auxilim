# -----------------------------
# Configurations à modifier
# -----------------------------
$localFilePath = "bin\Installer\AuxilimInstaller.exe"    # chemin du fichier à publier
$releaseDescription = "Première Release de dev"
$githubRepo = "auxilim/Auxilim"
$gitlabRepo = "auxilim/Auxilim"
# -----------------------------

# Import du module TOML si nécessaire
# Install-Module -Name Toml -Scope CurrentUser
Import-Module PSToml

# Lire le pyproject.toml
$file = Get-Content pyproject.toml
$obj = ConvertFrom-Toml $file
$releaseVersion = $obj.project.version
Write-Host "Release version: $releaseVersion"

# Créer un tag Git
git tag -a $releaseVersion -m "Release $releaseVersion"
git push github $releaseVersion
git push gitlab $releaseVersion
Write-Host "Tag $releaseVersion pushed to Git remotes"

# -----------------------------
# GitHub release
# -----------------------------
Write-Host "Creating GitHub release..."
gh release create $releaseVersion $localFilePath `
    -t "v$releaseVersion" `
    -n "$releaseDescription" `
    --repo $githubRepo
Write-Host "GitHub release created."

# -----------------------------
# GitLab release
# -----------------------------
Write-Host "Creating GitLab release..."
# glab syntax: glab release create <tag> --name <title> --description <desc> --assets-link "name=<file>,url=<url>"
# Ici on suppose que le fichier est déjà disponible en ligne ou via raw
# Pour uploader localement, il faut passer par l'API GitLab ou l'interface web
$filename = Split-Path $localFilePath -Leaf
$assetUrl = "https://gitlab.com/$gitlabRepo/-/raw/main/$filename"
$assetArg = "name=$filename,url=$assetUrl"

glab release create $releaseVersion `
    --name "v$releaseVersion" `
    --repo $gitlabRepo

glab release asset upload $releaseVersion $localFilePath `
    --repo $gitlabRepo


Write-Host "GitLab release created."


