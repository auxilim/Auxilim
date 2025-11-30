import json
from re import search

from browser_use import Agent, Browser
from browser_use.llm import ChatOpenAI
from pydantic import BaseModel

from node.ia.ai_model_management import AiModelManagement
from node.tools.json_registry import JsonRegistry


class BrowserUseWrapper:
    def __init__(self, logger, user_data_dir):
        self.logger = logger
        self.user_data_dir = user_data_dir
        self.model_manager = AiModelManagement(self.logger)
        self.json_registry = JsonRegistry()
        self.headless = self.json_registry.get_node_config('headless')
        self.browser_use_model = self.model_manager.browser_use_model

    async def run_login_task(self, element_registry: dict, browser: Browser):
        login_prompt = self.json_registry.get_prompt("login")
        task = login_prompt.format(json=element_registry)
        return await self.run_task(task, browser)

    async def run_upload_task(self, path: str, index: int, browser: Browser):
        json_task = {
            "index": index,
            "path": path}
        task = "Upload file to interactive element with file path. {}".format(json_task)
        return await self.run_task(task, browser, path)

    async def run_search_task(self, element_registry: dict, browser: Browser):
        search_prompt = self.json_registry.get_prompt("search")
        task = search_prompt.format(json=element_registry)
        return await self.run_task(task, browser)

    async def run_info_task(self, element_registry: dict, browser: Browser):
        info_prompt = self.json_registry.get_prompt("info")
        task = info_prompt.format(json=element_registry)
        return await self.run_task(task, browser)

    async def run_apply_task(self, element_registry: dict, browser: Browser):
        apply_prompt = self.json_registry.get_prompt("apply")
        task = apply_prompt.format(json=element_registry)
        return await self.run_task(task, browser)

    async def run_task(self, task: str, browser: Browser, upload_file: str = False) -> dict:
        """
        Exécute une tâche avec browser-use et force la sortie en JSON.
        """
        default_prompt = self.json_registry.get_prompt("default")
        final_task = (
            f"[TASK]: {task}\n"
            f"[RULES] {default_prompt}.\n"
        )

        browser.browser_profile.keep_alive = True
        # Crée l'agent avec la config de modèle (Ollama local)
        if upload_file:
            agent = Agent(task=final_task, llm=self.browser_use_model, browser=browser, verbose=True, available_file_paths=[
            upload_file])
        else:
            agent = Agent(task=final_task, llm=self.browser_use_model, browser=browser, verbose=True)
        history = await agent.run()

        try:
            return json.loads(history.final_result())
        except:
            return {
        "success": False,
        "element": None
        }
