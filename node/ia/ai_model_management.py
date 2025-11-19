import os
import platform
import shutil
import subprocess
import time
from logging import Logger

import requests
from browser_use.llm.ollama.chat import ChatOllama
from dotenv import load_dotenv
from browser_use.llm import ChatOpenAI
from openai import OpenAI
from node.tools.json_registry import JsonRegistry
from node.tools.tools import run_linux_script

load_dotenv()

class AiModelManagement:
    """
    Gère la création de modèles IA en fonction d'un fournisseur (ex: openai).
    """

    def __init__(self, logger: Logger):
        self.logger = logger

        self.json_registry = JsonRegistry()
        self.provider = self.json_registry.get_node_config("model_management")
        self.api_key = os.getenv("OPENAI_API_KEY")
        self.openai_model_name = "gpt-4.1-mini"

        #self.mistral_model_name = "mistral:7b-instruct-q4_K_M"
        self.mistral_model_name = "mistral-nemo"
        self.ollama_docker_image = "ollama/ollama:latest"
        self.ollama_container_name = "ollama-server"
        self.ollama_exe = "ollama"

        self.browser_use_model = self._initialize_model()
        self.chat_model = self._initialize_ai_chat()

    def _initialize_model(self):
        if self.provider == "openai":
            return ChatOpenAI(model=self.openai_model_name, api_key=self.api_key)
        elif self.provider == "local":
            return  ChatOllama(model=self.mistral_model_name, ollama_options={"temperature": 0.0, "num_predict": 1024})
        elif self.provider == "none":
            return None
        else:
            raise ValueError(f"❌ Fournisseur non supporté : {self.provider}")

    def _initialize_ai_chat(self):
        if self.provider == "openai":
            return OpenAI(api_key=self.api_key)
        if self.provider == "local":
            return ChatOllama(model="mistral:7b-instruct", ollama_options={"temperature": 0.0, "num_predict": 1024})
        elif self.provider == "none":
            return None
        else:
            raise ValueError(f"❌ Fournisseur non supporté : {self.provider}")

    def check_docker(self) -> bool:
        """Vérifie que Docker est installé et accessible"""
        try:
            subprocess.run(["docker", "--version"], check=True)
            self.logger.info("Docker is correctly installed on this platform.")
            return True
        except subprocess.CalledProcessError:
            self.logger.info("Docker is not installed on this platform.")
            return False

    def pull_ollama_docker_image(self):
        """Télécharge l'image Ollama depuis Docker Hub"""
        subprocess.run(["docker", "pull", self.ollama_docker_image], check=True)

    def is_ollama_model_available(self) -> bool:
        """
        Vérifie si un modèle Ollama est disponible localement.
        Retourne True si le modèle est installé et prêt, sinon False.
        """
        try:
            response = requests.get(f"http://localhost:11434/api/tags", timeout=3)
            response.raise_for_status()

            data = response.json()
            models = [m["name"] for m in data.get("models", [])]

            return self.openai_model_name in models

        except requests.exceptions.RequestException as e:
            print(f"⚠️ Impossible de contacter Ollama sur localhost : {e}")
            return False

    def run_ollama_container(self):
        """Lance Ollama dans un conteneur Docker"""
        subprocess.run([
            "docker", "run", "-d",
            "--name", self.ollama_container_name,
            "-p", f"11434:11434",
            self.ollama_docker_image
        ], check=True)

        # Attendre que le service soit prêt
        for _ in range(10):
            if not self.is_local_ollama_running():
                time.sleep(2)
        raise RuntimeError("❌ Ollama n'a pas démarré sur le port 11434")

    def pull_ollama_model_docker(self):
        """Télécharge le modèle dans Ollama via Docker"""
        subprocess.run([
            "docker", "exec", self.ollama_container_name,
            "ollama", "pull", self.mistral_model_name
        ], check=True)
        self.logger.debug("Successfully pulled Ollama model on docker.")

    def pull_ollama_model_exe(self):
        """Télécharge le modèle dans Ollama via Docker"""
        subprocess.run([
            "ollama", "pull", self.mistral_model_name
        ], check=True)
        self.logger.debug("Successfully pulled Ollama model for this exe.")

    def get_model_name(self):
        return self.openai_model_name

    def is_local_ollama_running(self) -> bool:
        try:
            res = requests.get("http://localhost:11434/api/tags", timeout=2)
            if res.status_code == 200:
                self.logger.debug("Ollama is up on http://localhost:11434")
                return True
            else:
                return False
        except requests.RequestException:
            return False

    def start_ollama_exe(self) -> bool:
        # This method will check if ollama is installed, and if yes it will start the process
        if shutil.which(self.ollama_exe):
            subprocess.Popen([self.ollama_exe, "serve"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(2)
            return True
        else:
            return False

    def install_ollama_docker(self):
        if self.check_docker():
            self.pull_ollama_docker_image()
            self.run_ollama_container()
            self.pull_ollama_model_docker()
            if self.is_local_ollama_running():
                self.logger.debug("Success to install and run the ollama docker installation.")
        else:
            self.logger.debug("Docker is not available. Please install Docker or choose a different method.")

    def define_model_management(self):
        # This method will define the way to install the local ollama model
        model_management = self.json_registry.get_node_config("model_management")
        if model_management in ("local", "docker") :
            if self.is_local_ollama_running():
                self.logger.debug("The local ollama installation is already running.")
            else:
                # Starting the model
                if model_management == "local":
                    self.logger.debug("Start the local ollama installation (EXE).")
                    if not self.start_ollama_exe():
                        self.install_local_ollama_model()

                    # Check if the model are present
                    if not self.is_ollama_model_available():
                        self.pull_ollama_model_exe()
                    else:
                        self.logger.debug("The model is already available for the exe.")

                elif model_management == "docker":
                    self.logger.debug("Start the ollama installation (DOCKER).")
                    self.run_ollama_container()

                    # Check if the model are present
                    if not self.is_ollama_model_available():
                        self.pull_ollama_model_docker()
                    else:
                        self.logger.debug("The model is already available for docker.")

        elif model_management == "openai":
            # Check only if the credentials has been set in the env file
            if self.api_key == "sk-xxxxxxxxxxxxxxxxxxxxxxxxxxxx":
                self.logger.debug("The OpenAi api key is not set in the env file. Please make sure to rename .env.example to .env and add you api key.")
            else:
                self.logger.debug("An api key for openai is defined in the .venv file.")
        else:
            self.logger.debug("There is no ai model defined. The apply process can be blocked.")

    def install_local_ollama_model(self):
        # This method will handle the installation of the local ollama model
        self.logger.info("Auxilim peut fonctionner avec le modèle IA mistral ollama, qui est gratuit est open source.")
        if platform.system() == "Windows":
            self.logger.debug("Pour installer ollama, aller sur https://ollama.com/download/windows puis relancer Auxilim")
        else:
            self.logger.info("L'installation d'ollama va commencer, elle peut prendre plusieurs minutes.")
            run_linux_script(os.path.join("scripts", "setup_ollama_mistral.sh"), self.logger)



