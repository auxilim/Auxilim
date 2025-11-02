import json
from re import search

from browser_use import Agent, Browser
from browser_use.llm import ChatOpenAI
from pydantic import BaseModel

from node.ia.ai_model_management import AiModelManagement
from node.tools.json_registry import JsonRegistry


class BrowserUseWrapper:
    def __init__(self, logger, user_data_dir, headless):
        self.model_manager = AiModelManagement()
        self.logger = logger
        self.headless = headless
        self.user_data_dir = user_data_dir
        self.json_registry = JsonRegistry()
        self.llm_model = self.model_manager.get_model()

    async def run_login_task(self, site: str):
        login_prompt = self.json_registry.get_prompt("login")
        output_required = self.json_registry.get_workflow_registry(site, "login")
        task = login_prompt.format(json=output_required)
        return await self.run_task(task, site)

    async def run_search_task(self, site: str, browser: Browser):
        search_prompt = self.json_registry.get_prompt("search")
        output_required = self.json_registry.get_workflow_registry(site, "search")
        task = search_prompt.format(json=output_required)
        return await self.run_task(task, site)

    async def run_info_task(self, site: str, browser: Browser):
        search_prompt = self.json_registry.get_prompt("info")
        output_required = self.json_registry.get_workflow_registry(site, "info")
        task = search_prompt.format(json=output_required)
        return await self.run_task(task, browser)

    async def run_apply_task(self, site: str):
        apply_prompt = self.json_registry.get_prompt("apply_bu")
        output_required = self.json_registry.get_workflow_registry(site, "apply")
        task = apply_prompt.format(json=output_required)
        return await self.run_task(task, site)

    async def run_task(self, task: str, browser) -> dict:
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
        )

        # Crée l'agent avec la config de modèle (Ollama local)
        agent = Agent(task=final_task, llm=self.llm_model, browser=browser, verbose=True)
        history = await agent.run()
        print(history.final_result())
        return json.loads(history.final_result())
