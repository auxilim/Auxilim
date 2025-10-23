import json
from re import search

from browser_use import Agent, Browser
from browser_use.llm import ChatOpenAI
from pydantic import BaseModel

from node.ia.ai_model_management import AiModelManagement


class BrowserUseAgent:
    def __init__(self, json_registry, logger, user_data_dir, headless):
        self.model_manager = AiModelManagement(provider="openai")
        self.logger = logger
        self.headless = headless
        self.user_data_dir = user_data_dir
        self.json_registry = json_registry
        self.llm_model = self.model_manager.get_model()

    async def run_login_task(self, site: str, url: str, username: str, password: str):
        login_prompt = self.json_registry.get_prompt("login")
        output_required = self.json_registry.get_workflow_registry(site, "login")
        task = login_prompt.format(
            login_url=url,
            username=username,
            password=password,
            output=output_required
        )
        return await self.run_task(task, site)

    async def run_search_task(self, site: str, url: str, username: str, password: str):
        #await self.run_login_task(site, url, username, password)
        search_prompt = self.json_registry.get_prompt("search")
        output_required = self.json_registry.get_workflow_registry(site, "search")
        task = search_prompt.format(
            search_url=url,
            output=output_required
        )
        return await self.run_task(task, site)

    async def run_apply_task(self, site: str):
        #await self.run_login_task(site, url, username, password)
        apply_prompt = self.json_registry.get_prompt("apply_bu")
        output_required = self.json_registry.get_workflow_registry(site, "apply")
        user_info = self.json_registry.get_global_user_info()
        task = apply_prompt.format(
            apply_url="https://www.linkedin.com/jobs/view/4299535356",
            user_info=user_info,
            output=output_required
        )
        return await self.run_task(task, site)

    async def run_task(self, task: str, site: str) -> dict:
        """
        Exécute une tâche avec browser-use et force la sortie en JSON.
        :param task: description en langage naturel (ex: "chercher Python jobs")
        :param site: ex: "indeed.com"
        :param role_list: liste des rôles attendus (ex: ["search_input", "search_button", "search_result"])
        :return: dict JSON {"selectors": {...}, "jobs": [...]}
        """
        default_prompt = self.json_registry.get_prompt("default")
        final_task = (
            f"[TASK]: {task}\n"
            f"[RULES] {default_prompt}.\n"
            f"[CONTEXT]: Site : {site}\n"
        )

        # Crée l'agent avec la config de modèle (Ollama local)
        browser = Browser(
            user_data_dir=self.user_data_dir,
            headless=False,
        )
        agent = Agent(task=final_task, llm=self.llm_model, browser=browser)
        history = await agent.run()
        return json.loads(history.final_result())
