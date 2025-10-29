import os
from dotenv import load_dotenv
from browser_use.llm import ChatOpenAI, ChatBrowserUse
from openai import OpenAI

load_dotenv()

class AiModelManagement:
    """
    Gère la création de modèles IA en fonction d'un fournisseur (ex: openai).
    """

    def __init__(self, provider: str):
        self.provider = provider.lower().strip()
        self.api_key = os.getenv("OPENAI_API_KEY")
        self.model_name = os.getenv("OPENAI_MODEL")

        if not self.api_key or not self.model_name:
            raise ValueError("❌ OPENAI_API_KEY et OPENAI_MODEL doivent être définis dans le fichier .env")

        self.model = self._initialize_model()
        self.chat_model = self._initialize_ai_chat()

    def _initialize_model(self):
        if self.provider == "openai":
            # SDK officiel OpenAI
            return OpenAI(api_key=self.api_key)
        elif self.provider == "auxilim":
            # Version LangChain
            return  ChatOpenAI(
                model="mistral:7b-instruct-q4_K_M",
                base_url="http://api.auxilim.fr:11434/v1",
                api_key="ollama",  # Valeur arbitraire exigée par LangChain
            )
        elif self.provider == "local":
            # Version LangChain
            return  ChatOpenAI(
                model="mistral:7b-instruct-q4_K_M",
                base_url="http://localhost:11434/v1",
                api_key="ollama",  # Valeur arbitraire exigée par LangChain
            )
        else:
            raise ValueError(f"❌ Fournisseur non supporté : {self.provider}")

    def _initialize_ai_chat(self):
        if self.provider == "openai":
            return ChatOpenAI(model=self.model_name, api_key=self.api_key)
        else:
            raise ValueError(f"❌ Fournisseur non supporté : {self.provider}")

    def get_model(self):
        return self.model

    def get_chat_model(self):
        return self.chat_model

    def get_model_name(self):
        return self.model_name
