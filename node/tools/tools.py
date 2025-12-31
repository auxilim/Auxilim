import hashlib
import json
import os
import re
import subprocess
import sys
from logging import Logger
from pathlib import Path

import tldextract
from bs4 import BeautifulSoup
from typing import Tuple, Optional, Any, List
import secrets
import string


def zipdir(path, ziph):
    # ziph is zipfile handle
    for root, dirs, files in os.walk(path):
        for file in files:
            ziph.write(os.path.join(root, file),
                       os.path.relpath(os.path.join(root, file), os.path.join(path, '..')))


def get_md5(path):
    """Retourne le hash MD5 d'un fichier."""
    try:
        with open(path, "rb") as f:
            md5 = hashlib.md5()
            while chunk := f.read(4096):  # Lire le fichier par morceaux de 4KB
                md5.update(chunk)
        return md5.hexdigest()
    except FileNotFoundError:
        return "Erreur: Fichier introuvable"
    except Exception as e:
        return f"Erreur: {e}"


def generate_strong_password(length: int = 16) -> str:
    if length < 3:
        raise ValueError("La longueur du mot de passe doit être >= 3")

    lowercase = string.ascii_lowercase
    uppercase = string.ascii_uppercase
    digits = string.digits

    # Garantir au moins un caractère de chaque type
    password_chars = [
        secrets.choice(lowercase),
        secrets.choice(uppercase),
        secrets.choice(digits),
    ]

    # Compléter le reste du mot de passe
    all_chars = lowercase + uppercase + digits
    password_chars += [secrets.choice(all_chars) for _ in range(length - 3)]

    # Mélanger pour éviter un ordre prévisible
    secrets.SystemRandom().shuffle(password_chars)

    return "".join(password_chars)


def define_current_format() -> str:
    """
    Returns 'py' if the script is running as a .py file,
    'exe' if running as a compiled executable,
    otherwise returns the actual file extension.
    """
    # sys.argv[0] contains the path of the currently running executable or script
    current_file = sys.argv[0]

    # Fallback to __file__ if argv[0] is empty (very rare case)
    if not current_file:
        current_file = __file__

    _, ext = os.path.splitext(current_file)

    # Normalize the extension (ext includes the dot, e.g. ".py")
    if ext.lower() == ".py":
        return "py"
    elif ext.lower() == ".exe":
        return "exe"
    else:
        return "None"


def minify_html(html: str, keep_attrs=("id", "class", "href", "src", "alt", "title", "aria-label", "data-*")) -> str:
    """
    Réduit la taille du HTML en supprimant les balises inutiles et les attributs non-essentiels.

    :param html: contenu HTML brut
    :param keep_attrs: tuple des attributs qu'on veut conserver
    :return: HTML réduit en texte
    """
    soup = BeautifulSoup(html, "html.parser")

    # Supprimer les balises inutiles
    for tag in soup(["script", "style", "meta", "link", "noscript", "iframe", "svg"]):
        tag.decompose()

    # Nettoyer les attributs
    for tag in soup.find_all(True):
        allowed = {}
        for attr, value in list(tag.attrs.items()):
            if any(attr.startswith(k.rstrip("*")) for k in keep_attrs):
                allowed[attr] = value
        tag.attrs = allowed

    # Supprimer les commentaires HTML
    for comment in soup.find_all(string=lambda text: isinstance(text, (str,)) and text.strip().startswith("<!--")):
        comment.extract()

    # Réduire les espaces
    cleaned_html = " ".join(soup.prettify().split())

    return cleaned_html


def split_selector_attribute(s: str) -> Tuple[str, Optional[str]]:
    """
    Sépare une chaîne de type 'selector@attribute' en (selector, attribute).
    Si aucun '@' n'est présent, retourne (s, None).
    """
    if "@" in s:
        selector, attribute = s.split("@", 1)  # on coupe seulement au premier '@'
        return selector.strip(), attribute.strip()
    return s.strip(), None


def extract_job_id(url: str) -> str | None | Any:
    """
    Extrait l'ID de l'offre depuis une URL du type '/jobs/view/<job_id>/...'
    """
    match = re.search(r"/jobs/view/(\d+)(?:/|$)", url)
    if match:
        return match.group(1)
    return None


def get_domain_root(url: str) -> str:
    extracted = tldextract.extract(url)
    return extracted.domain


def get_user_resume(directory: str) -> List[str]:
    """
    Return the filenames (str) of all files in the given directory.
    """
    path = Path(directory)

    if not path.exists() or not path.is_dir():
        return []

    return [p.name for p in path.iterdir() if p.is_file()]

def get_powershell_execution_policy():
    result = subprocess.run(
        ["powershell", "-Command", "Get-ExecutionPolicy -Scope CurrentUser"],
        capture_output=True,
        text=True
    )
    return result.stdout.strip()


def run_linux_script(script_path: str, logger: Logger):
    """
    Donne les droits d'exécution à un script et le lance sous Linux.
    :param script_path: Chemin complet vers le script (ex: "/home/user/monscript.sh")
    """
    if not os.path.exists(script_path):
        raise FileNotFoundError(f"Le script {script_path} n'existe pas.")

    try:
        # 1️⃣ Donner les droits d'exécution (chmod +x)
        subprocess.run(["chmod", "+x", script_path], check=True)

        # 2️⃣ Exécuter le script
        result = subprocess.run([script_path], capture_output=True, text=True, check=True)

        logger.info("---- Sortie standard ----")
        logger.info(result.stdout)
        logger.info("-------------------------")

    except subprocess.CalledProcessError as e:
        logger.error(f"Erreur lors de l'exécution du script : {e}")
        logger.error(f"Code de retour : {e.returncode}")
        logger.error(f"Sortie d'erreur :\n{e.stderr}")


def str_to_dict(s: str):
    try:
        data = json.loads(s)
        if isinstance(data, dict):
            return data
        return None
    except json.JSONDecodeError:
        return None

"""@classmethod
    si = subprocess.STARTUPINFO()
            si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
            os.chdir(cls.default_folder)
            subprocess.Popen([os.path.join(cls.default_folder, 'scripts', 'update.bat')],
                             cwd=cls.default_folder, startupinfo=si, stdin=None,
                             stdout=None, stderr=None, close_fds=True, creationflags=subprocess.CREATE_NO_WINDOW)
    def repo_management(cls):
        repo = git.Repo(cls.default_folder)
        repo.git.reset('--hard')  # blast any current changes
        repo.heads.origin.checkout()  # ensure master is checked out
        repo.remotes.origin.pull()  # pull in the changes from the remote

        # Checking if the latest tag of the repo is different from the one in the config file
        tags = sorted(repo.tags, key=lambda t: t.commit.committed_datetime)
        latest_tag = tags[-1]
        if latest_tag.name != cls.version:
            url = "https://github.com/auxilim/node_server_release/releases/download/" + latest_tag.name + "/AuxilimNode.exe"
            download_auxilim_node_update(url, os.path.join(cls.default_folder, 'newRelease.exe'))
            cls.version = latest_tag.name
            cls.config_file_edit()
            cls.update_process_required = True"""