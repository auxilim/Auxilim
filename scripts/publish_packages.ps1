# -----------------------------
# Configurations à modifier
# -----------------------------
$localFilePath = "bin\"    # chemin du fichier à publier
$releaseDescription = "Description de la release"
$githubRepo = "auxilim/Auxilim"
$gitlabRepo = "auxilim/Auxilim"
# -----------------------------

# Import du module TOML si nécessaire
# Install-Module -Name Toml -Scope CurrentUser
Import-Module Toml

# Lire le pyproject.toml
$file = Get-Content pyproject.toml
$obj = ConvertFrom-Toml $file
$releaseVersion = $obj.project.version
Write-Host "Release version: $releaseVersion"

# Créer un tag Git
git tag -a $releaseVersion -m "Release $releaseVersion"
git push origin $releaseVersion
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
$assetLink = "name=$(Split-Path $localFilePath -Leaf),url=https://gitlab.com/$gitlabRepo/-/raw/main/$(Split-Path $localFilePath -Leaf)"
glab release create $releaseVersion `
    --name "v$releaseVersion" `
    --description "$releaseDescription" `
    --assets-link $assetLink `
    --repo $gitlabRepo
Write-Host "GitLab release created."
