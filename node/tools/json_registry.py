import configparser
import datetime
import json
import os
import re
import shutil
from typing import Optional, Dict


class JsonRegistry:
    def __init__(self):
        self.element_registry_path = "data/element_registry.json"
        self.prompt_path = "data/prompt.txt"
        self.user_info_path = "data/user_info.json"
        self.node_config_path = "data/node_config.json"
        self.questions_path = "data/questions.json"
        self.version_path = "VERSION"
        self.prompt_data = self._load_prompts(self.prompt_path)
        self.version_data = self._load_prompts(self.version_path)
        self.element_registry_data = self._load(self.element_registry_path)
        self.user_info_data = self._load(self.user_info_path)
        self.node_config_data = self._load(self.node_config_path)
        self.questions_data = self._load(self.questions_path)

    def _load(self, path) -> dict:
        if not os.path.exists(path):
            return {}
        with open(path, "r", encoding="utf-8") as f:
            try:
                return json.load(f)
            except json.JSONDecodeError:
                return {}

    def _load_prompts(self, path: str) -> dict:
        config = configparser.ConfigParser()
        config.read(path, encoding="utf-8-sig")

        return {
            section: config[section]["text"].strip()
            for section in config.sections()
        }

    def _save(self, path, data):
        # Before changing an element to the file, the original will be saved in data/save
        #if os.path.exists(os.path.join("data", "element_registry.json")):
            #shutil.copy(os.path.join("data", "element_registry.json"), os.path.join("data", "save", "element_registry_{}.json".format(datetime.date.today())))

        with open(path, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=4, ensure_ascii=False)

    def _ensure_file_exists(self, filepath, data) -> None:
        """Create the file if missing, initialized with an empty dict."""
        folder = os.path.dirname(filepath)
        if folder and not os.path.exists(folder):
            os.makedirs(folder, exist_ok=True)

        if not os.path.exists(filepath):
            with open(filepath, "w", encoding="utf-8") as f:
                json.dump(data, f, indent=4)

    def get_element(self, job_board: str, workflow: str, step: str) -> dict:
        return self.element_registry_data.get("elements_registry").get(job_board, {}).get(workflow, {}).get(step,{})

    def get_element_registry(self, job_board: str, workflow: str, step: str) -> Optional[str]:
        """Retrieve selectors for a specific job board workflow step"""
        return self.element_registry_data.get("elements_registry").get(job_board, {}).get(workflow, {}).get(step, {}).get("element")

    def get_type_registry(self, job_board: str, workflow: str, step: str) -> Optional[str]:
        """Retrieve selectors for a specific job board workflow step"""
        return self.element_registry_data.get("elements_registry").get(job_board, {}).get(workflow, {}).get(step, {}).get("type")

    def get_workflow_registry(self, job_board: str, workflow: str) -> Optional[str]:
        return self.element_registry_data.get("elements_registry").get(job_board, {}).get(workflow, {})

    def get_job_board_registry(self, job_board: str) -> Optional[dict]:
        return self.element_registry_data.get("elements_registry").get(job_board, {})

    def check_job_board_exists(self, job_board: str) -> bool:
        return self.element_registry_data.get("elements_registry").get(job_board) is not None

    def set_element_registry(self, job_board: str, workflow: str, step: str, selectors: str):
        """Set/update selectors for a specific job board workflow step"""
        self.element_registry_data["elements_registry"][job_board][workflow][step]["element"] = selectors
        self._save(self.element_registry_path, self.element_registry_data)

    def add_job_board_registry(self, job_board: str, workflow: str, data: dict):
        """
        Add a new job board workflow to the elements registry.

        :param job_board: Name of the job board (e.g. 'linkedin')
        :param workflow: Name of the workflow/step (e.g. 'check1')
        :param data: Dict describing the workflow element
        """

        registry = self.element_registry_data.setdefault("elements_registry", {})

        # Create job board if it does not exist
        if job_board not in registry:
            registry[job_board] = {}

        # Optional: prevent overwriting an existing workflow
        if workflow in registry[job_board]:
            raise ValueError(
                f"Workflow '{workflow}' already exists for job board '{job_board}'"
            )

        registry[job_board][workflow] = data

        self._save(self.element_registry_path, self.element_registry_data)

    def set_element_registry_from_step(self, step: str, element: str):
        stack = [self.element_registry_data.get("elements_registry", {})]

        while stack:
            current = stack.pop()
            for key, value in current.items():
                if key == step and isinstance(value, dict):
                    value["element"] = element
                    self._save(self.element_registry_path, self.element_registry_data)
                    return
                elif isinstance(value, dict):
                    stack.append(value)

        raise ValueError(f"Element '{step}' not find in set_element_registry_from_step")

    def set_type_registry(self, job_board: str, workflow: str, step: str, selectors: str):
        """Set/update selectors for a specific job board workflow step"""
        self.element_registry_data["elements_registry"][job_board][workflow][step]["type"] = selectors
        self._save(self.element_registry_path, self.element_registry_data)

    def set_status_registry(self, step: str, status: str):
        stack = [self.element_registry_data.get("elements_registry", {})]
        while stack:
            current = stack.pop()
            for key, value in current.items():
                if key == step and isinstance(value, dict):
                    value["status"] = status
                    self._save(self.element_registry_path, self.element_registry_data)
                    return
                elif isinstance(value, dict):
                    stack.append(value)
        raise ValueError(f"Element '{step}' not find in set_status_registry")

    def set_order_registry(self, step: str, order: str):
        stack = [self.element_registry_data.get("elements_registry", {})]
        while stack:
            current = stack.pop()
            for key, value in current.items():
                if key == step and isinstance(value, dict):
                    value["order"] = order
                    self._save(self.element_registry_path, self.element_registry_data)
                    return
                elif isinstance(value, dict):
                    stack.append(value)
        raise ValueError(f"Element '{step}' not find in set_order_registry")

    def get_prompt(self, workflow: str) -> Optional[str]:
        """Retrieve prompt text for a specific workflow"""
        return self.prompt_data.get(workflow)

    def get_user_info(self, key: str) -> Optional[str | dict]:
        """Retrieve selectors for a specific job board workflow step"""
        return self.user_info_data.get("user_info").get(key, {})

    def get_global_user_info(self) -> dict:
        return self.user_info_data.get("user_info")

    def set_user_info(self, key: str, value: str | dict):
        """Set/update selectors for a specific job board workflow step"""
        self.user_info_data["user_info"][key] = value
        self._save(self.user_info_path, self.user_info_data)

    def find_step_location(self, step_name: str) -> Optional[dict]:
        """Retrieve workflow and job_board for a specific job board step"""
        elements_registry = self.element_registry_data.get("elements_registry", {})

        for job_board, workflows in elements_registry.items():
            for workflow_name, steps in workflows.items():
                if step_name in steps:
                    return {
                        "job_board": job_board,
                        "workflow": workflow_name,
                    }

        return None

    def get_global_user_info_job_board_identification(self):
        return self.user_info_data.get("elements_registry").get("job_board_identification", {})

    def get_user_info_job_board_identification(self, job_board: str, key: str) -> Optional[str]:
        return self.user_info_data.get("elements_registry").get("job_board_identification", {}).get(job_board).get(key, {})

    def set_user_info_job_board_identification(self, job_board: str, key: str, value: str):
        self.user_info_data["user_info"]["job_board_identification"][job_board][key] = value
        self._save(self.user_info_path, self.user_info_data)

    def add_user_info_job_board_identification(self, job_board: str):
        self.user_info_data["user_info"]["job_board_identification"].setdefault(job_board, {
            "login": "",
            "password": "",
            "otp": "",
            "resume_path": ""
        })

    def get_node_config(self, key: str) -> str|bool:
        """Retrieve selectors for a specific job board workflow step"""
        return self.node_config_data.get("node_config").get(key)

    def set_node_config(self, key: str, value: str|bool):
        """Set/update selectors for a specific job board workflow step"""
        self.node_config_data["node_config"][key] = value
        self._save(self.node_config_path, self.node_config_data)

    def get_global_questions(self):
        return self.questions_data.get("questions")

    def add_question(self, text: str, qtype: str, answer_proposition: str, user_answer: str = "none") -> str:
        """Add a new question with an auto-incremented key (q_N). Returns the question key."""
        questions: Dict[str, dict] = self.questions_data["questions"]

        # Optionnel : éviter d'ajouter deux fois la même question texte
        # Uncomment si tu veux empêcher les doublons :
        for k, q in questions.items():
            if q.get("text") == text:
                return q.get("key")

        # Trouver le prochain index libre en analysant les clés existantes q_<N>
        max_index = -1
        pattern = re.compile(r"^q_(\d+)$")
        for key in questions.keys():
            m = pattern.match(key)
            if m:
                idx = int(m.group(1))
                if idx > max_index:
                    max_index = idx

        new_index = max_index + 1
        new_key = f"q_{new_index}"

        questions[new_key] = {
            "text": text,
            "type": qtype,
            "answer_proposition": answer_proposition,
            "user_answer": user_answer
        }
        self._save(self.questions_path, self.questions_data)
        return new_key

    def get_unanswered_questions(self) -> list[dict]:
        """Retourne une liste de dict des questions sans réponse"""
        questions = self.get_global_questions()
        if not questions:
            return []

        return [
            q_data
            for q_data in questions.values()
            if q_data.get("user_answer") == "none"
        ]

    def set_user_answer(self, question_text: str, answer: str) -> bool:
        """
        Met à jour le champ user_answer d'une question identifiée par son texte.
        Retourne True si une question a été modifiée, sinon False.
        """
        questions = self.get_global_questions()
        if not questions:
            return False

        for q_id, q_data in questions.items():
            if q_data.get("text") == question_text:
                q_data["user_answer"] = answer
                return True  # mise à jour effectuée

        return False

    def find_question_by_text(self, text: str) -> str:
        """Find a question by its 'text'. Returns the question dict or {} if not found."""
        questions = self.questions_data.get("questions", {})
        for question in questions.values():
            if question.get("text") == text:
                return question.get("user_answer", "none")
        return "none"

    def init_user_info(self):
        """Initialize file with default user info fields (only missing keys)."""
        default_data = {
            "user_info": {
                "id": "0",
                "name": "",
                "lastname": "",
                "mail": "",
                "phone_number": "",
                "city": "",
                "country": "",
                "last_log_upload": "0",
                "role": "user",
                "node_execution": "none",
                "scheduled_task": {
                    "enabled": "n",
                    "interval": "30",
                    "execution_mode": "exe"
                },
                "job_board_identification": {},
                "search_profile": {}
            }
        }
        self._ensure_file_exists(self.user_info_path, default_data)
        self.user_info_data = self._load(self.user_info_path)

    def init_node_config(self):
        """Initialize file with default node config fields (only missing keys)."""
        default_data = {
            "node_config": {
                "id": 0,
                "version": "0",
                "headless": True,
                "model_management": "none"
            }
        }
        self._ensure_file_exists(self.node_config_path, default_data)
        self.node_config_data = self._load(self.node_config_path)

    def init_question(self):
        default_data = {
            "questions": {
            }
        }
        self._ensure_file_exists(self.questions_path, default_data)
        self.questions_data = self._load(self.questions_path)

    def generate_new_profile_id(self, profiles):
        """Retourne un nouvel ID numérique unique sous forme de chaîne."""
        if not profiles:
            return "1"
        existing_ids = [int(p["id"]) for p in profiles if str(p.get("id", "")).isdigit()]
        return str(max(existing_ids) + 1) if existing_ids else "1"

    def add_search_profile(self, search_profile: dict):
        """
        Ajoute un nouveau profil de recherche avec un ID généré automatiquement.
        """
        search_profiles = self.user_info_data.get("user_info").get("search_profile", {})
        last_id = list(search_profiles.keys())[-1]
        self.user_info_data["user_info"]["search_profile"][str(int(last_id)+1)] = search_profile
        self._save(self.user_info_path, self.user_info_data)

    def update_search_profile(self, profile_id: str, profile: dict):
        """
        Met à jour un profil de recherche existant selon son 'profile_id'.
        """
        search_profiles = self.user_info_data.get("user_info").get("search_profile", {})

        # Vérifie que le profil existe bien
        if profile_id not in search_profiles:
            raise ValueError(f"No profile found for {str(profile_id)} in update_search_profile")

        search_profiles[profile_id].update(profile)
        self.user_info_data["search_profiles"] = search_profiles
        self._save(self.user_info_path, self.user_info_data)

    def get_search_profile(self, profile_id: str) -> dict:
        search_profiles = (
            self.user_info_data
            .get("user_info", {})
            .get("search_profile", {})
        )

        if profile_id not in search_profiles:
            raise ValueError(
                f"No profile found for {profile_id} in get_search_profile"
            )

        # Récupération du profil
        profile = search_profiles[profile_id]

        # Ajouter l'ID au dictionnaire retourné
        return {
            "id": profile_id,
            **profile
        }

    def delete_search_profile(self, profile_id: str):
        """
        Supprime un profil de recherche selon son 'id'.
        """
        search_profiles = self.user_info_data.get("user_info").get("search_profile", {})
        new_profiles = [p for p in search_profiles if p.get("id") != profile_id]

        if len(new_profiles) == len(search_profiles):
            raise ValueError(f"No profile found for {str(profile_id)} in delete_search_profile")

        self.user_info_data["user_info"]["search_profiles"] = new_profiles
        self._save(self.user_info_path, self.user_info_data)

    def format_browser_use_selectors(self, job_board: str, workflow: str, json_data: dict):
        """
        Extrait uniquement les sélecteurs CSS et les infos job (titre, entreprise, lieu, description)
        depuis le bloc brut retourné par browser-use.
        """
        elements_only = {k: v["element"] for k, v in json_data.items()}
        for step_name, selector in elements_only.items():
            self.set_element_registry(job_board=job_board, workflow=workflow, step=step_name, selectors=selector)

        elements_only = {k: v["type"] for k, v in json_data.items()}
        for step_name, selector in elements_only.items():
            self.set_type_registry(job_board=job_board, workflow=workflow, step=step_name, selectors=selector)

        elements_only = {k: v["status"] for k, v in json_data.items()}
        for step_name, selector in elements_only.items():
            self.set_status_registry(step_name, "success")

    def get_version(self, element:str):
        return self.version_data.get(element)

    def set_version(self, section: str, value: str):
        """
        Modifie une valeur dans un fichier INI.

        :param path: Chemin du fichier INI (ex: 'licence.ini')
        :param target: Chemin logique interne, ex: 'Licence.text' ou 'SectionName.key'
        :param new_value: La nouvelle valeur à écrire
        """

        self.version_data[section] = value

        # 2️⃣ Écrire le fichier INI sur le disque
        config = configparser.ConfigParser()

        # reconstruire le ConfigParser à partir de self.version_data
        for sec, text in self.version_data.items():
            config[sec] = {"text": text}

        # sauvegarde
        with open(self.version_path, "w", encoding="utf-8") as f:
            config.write(f)
