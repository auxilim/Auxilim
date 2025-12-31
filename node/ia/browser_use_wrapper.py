import json
import os
import re
from re import search

from browser_use import Agent, Browser
from browser_use.llm import ChatOpenAI
from pydantic import BaseModel

from node.ia.ai_model_management import AiModelManagement
from node.tools.json_registry import JsonRegistry
from node.tools.tools import get_user_resume


class BrowserUseWrapper:
    def __init__(self, logger, user_data_dir):
        self.logger = logger
        self.user_data_dir = user_data_dir
        self.model_manager = AiModelManagement(self.logger)
        self.json_registry = JsonRegistry()
        self.headless = self.json_registry.get_node_config('headless')
        self.browser_use_model = self.model_manager.browser_use_model

    def format_browser_use_history(self, history) -> dict:
        # This method will format the history from browser use and return a dict
        error_dict = {"success": False,"element": None}
        if isinstance(history, str):
            # If the history is a str, the reason come usually from the fact that the history failed
            self.logger.debug("The browser use history is str: " + history)
            return {
                "success": False,
                "element": None
            }
        elif isinstance(history, dict):
            return history
        else:
            if history.is_successful():
                self.logger.debug("The browser use history is successful: " + str(history.final_result()))
                try:
                    # Supprime les espaces Unicode invisibles
                    cleaned = re.sub(r'[\u00A0\u2000-\u200B\u202F\u205F\u3000]', ' ', history.final_result())

                    # Parse the result
                    parsed = json.loads(cleaned)
                    return parsed if isinstance(parsed, dict) else error_dict
                except (json.JSONDecodeError, TypeError):
                    return error_dict
            else:
                self.logger.debug("The browser use history is unsuccessful: " + str(history.final_result()))
                # Supprime les espaces Unicode invisibles
                cleaned = re.sub(r'[\u00A0\u2000-\u200B\u202F\u205F\u3000]', ' ', history.final_result())

                # Parse the result
                parsed = json.loads(cleaned)
                return parsed if isinstance(parsed, dict) else error_dict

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

    async def run_finish_apply_task(self, element_registry: dict, url: str, resume_path: str, browser: Browser):
        apply_prompt = self.json_registry.get_prompt("apply")
        resume_path = os.path.join(os.getcwd(), "resume", resume_path)
        finish_apply_prompt = self.json_registry.get_prompt("finish_apply")
        task = finish_apply_prompt.format(apply_prompt=
            apply_prompt.format(
            json=element_registry,
            apply_url=url,
            resume_path=resume_path,
            user_data=self.json_registry.get_global_user_info()))
        return await self.run_task(task, browser)

    async def run_apply_task(self, element_registry: dict, url: str, resume_path: str, browser: Browser):
        apply_prompt = self.json_registry.get_prompt("apply")
        resume_path = os.path.join(os.getcwd(), "resume", resume_path)
        task = apply_prompt.format(
            json=element_registry,
            apply_url=url,
            resume_path=resume_path,
            user_data=self.json_registry.get_global_user_info())
        return await self.run_task(task, browser, resume_path)

    async def run_task(self, task: str, browser: Browser,  resume_path: str = None) -> dict:
        """
        Exécute une tâche avec browser-use et force la sortie en JSON.
        """
        default_prompt = self.json_registry.get_prompt("default")
        final_task = (
            f"[TASK]: {task}\n"
            f"[RULES]: {default_prompt}.\n"
        )

        # Browser use Settings
        browser.browser_profile.keep_alive = True  # The browser will stay alive after the operation

        # Create the agent and start it
        if resume_path:
            agent = Agent(task=task, llm=self.browser_use_model, browser=browser, verbose=True, available_file_paths=[resume_path])
        else:
            agent = Agent(task=task, llm=self.browser_use_model, browser=browser, verbose=True)

        history = await agent.run()
        return self.format_browser_use_history(history)
