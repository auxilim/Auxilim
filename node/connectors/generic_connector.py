from node.tools.job_offer_db import JobOfferDB
from node.tools.json_registry import JsonRegistry
from node.tools.tools import get_domain_root


class GenericConnector:
    """
    This class is a generic connector to access any website that host a job offer
    """

    def __init__(self, web_navigator, browser_use_agent, ai_web_analyzer, logger):
        self.json_registry = JsonRegistry()
        self.job_offer_db = JobOfferDB()
        self.browser_use_agent = browser_use_agent
        self.ai_web_analyzer = ai_web_analyzer
        self.web_navigator = web_navigator
        self.logger = logger
        self.resume_path = None
        self.apply_format = None
        self.logged = False

    async def set_up(self):
        await self.web_navigator.start()

    def extract_question_from_browser_use_history(self, history: dict):
        """This method extracts the question from the browser use history"""

        for step_key, step in history.items():
            if not isinstance(step, dict):
                continue

            # On ne garde que les blocs correspondant à des questions
            if step.get("answer_type") != "question":
                continue

            # Texte de la question
            question_text = step.get("description")
            if not question_text:
                continue  # impossible d'ajouter une question sans texte

            # Type de question (checkbox, select, text_field, etc.)
            qtype = step.get("type", "other")

            # Propositions de réponse
            # expected_values peut être:
            # - "none"
            # - "yes;no;maybe"
            # - une chaîne libre
            expected_values = step.get("expected_values", "none")
            if expected_values is None:
                expected_values = "none"

            # Ajout de la question
            self.json_registry.add_question(
                text=question_text,
                qtype=qtype,
                answer_proposition=expected_values,
                user_answer="none"
            )

    def execute_actions(self, action: dict):
        """This method will execute a web action (navigate, click, fill) of a job board"""
        self.logger.debug("Start to process this action: " + str(action))
        if action["action"] == "click":
            self.web_navigator.click(action)
        elif action["action"] == "fill":
            if action["type"] == "text_element":
                # Checking first if the key exists in the user_info json
                key = self.json_registry.get_user_info(action["answer_type"])
                if key:
                    self.logger.debug("The key {} exists in the user info data json.".format(key))
                    self.web_navigator.fill_text(key, element_registry=action)
                elif key == "question":
                    # Retrieve the user answer
                    user_answer = self.json_registry.find_question_by_text(action["text"])

                    if user_answer == "none":
                        self.logger.debug(
                            "Missing answer for this question {}, it will be added to the question database if not exist.".format(
                                question_text))
                        # Adding the questions to the database
                        question_key = self.json_registry.add_question(question_text, question_type, answer_proposition)

                        # Adding the question id to the missing_question field of the job offer
                        self.job_offer_db.add_offer_missing_questions(url, question_key)

                        answer_missing = True
                else:
                    self.logger.debug("The key {} does not exist in the user info data json.".format(str(action["answer_type"])))
                    self.logger.debug("This element will be set on error.")
                    self.json_registry.set_status_registry()
            elif action["type"] == "select":
                key = self.json_registry.get_user_info(action["answer_type"])
                if key:
                    self.logger.debug("The key {} exists in the user info data json.".format(key))
                    self.web_navigator.fill_select(key, element_registry=action)
                else:
                    self.logger.debug("The key {} does not exist in the user info data json.".format(str(action["answer_type"])))
                    self.logger.debug("This element will be set on error.")
                    self.json_registry.set_status_registry()
            elif action["type"] == "checkbox":
                key = self.json_registry.get_user_info(action["answer_type"])
                if key:
                    self.logger.debug("The key {} exists in the user info data json.".format(key))
                    self.web_navigator.fill_checkbox(key, element_registry=action)
                else:
                    self.logger.debug(
                        "The key {} does not exist in the user info data json.".format(str(action["answer_type"])))
                    self.logger.debug("This element will be set on error.")
                    self.json_registry.set_status_registry()
        elif action["action"] == "upload":
            self.web_navigator.upload_file()
        else:
            self.logger.error("Unknown action: " + str(action))


    async def get_info(self, url: str) -> dict[str]:
        # This method will go to page of the job offer and collect the important information
        if not self.web_navigator.page:
            await self.set_up()

        # Get the name of the job board from the url
        job_board = get_domain_root(url)

        # Check if the website is already known in the element registry json
        if self.json_registry.check_job_board_exists(job_board):
            # Go to the job offer url
            await self.web_navigator.go_to(url)

            title_element = self.json_registry.get_element(job_board, "info", "job_offer_title")
            location_element = self.json_registry.get_element(job_board, "info", "job_offer_location")
            company_element = self.json_registry.get_element(job_board, "info", "job_offer_company")
            salary_element = self.json_registry.get_element(job_board, "info", "job_offer_salary")
            description_element = self.json_registry.get_element(job_board, "info", "job_offer_description")
            contract_element = self.json_registry.get_element(job_board, "info","job_offer_contract")

            job_offer_title = await self.web_navigator.get_text(element_registry=title_element)
            job_offer_location = await self.web_navigator.get_text(element_registry=location_element)
            job_offer_company = await self.web_navigator.get_text(element_registry=company_element)
            job_offer_salary = await self.web_navigator.get_text(element_registry=salary_element, required=False)
            job_offer_description = await self.web_navigator.get_text(element_registry=description_element, required=False)
            job_offer_contract = await self.web_navigator.get_text(element_registry=contract_element, required=False)

            return {
                "id": url,
                "title": job_offer_title or "unknown",
                "location": job_offer_location or "unknown",
                "company": job_offer_company or "unknown",
                "salary": job_offer_salary or "unknown",
                "description": job_offer_description.replace("À propos de l’offre d’emploi  ", "") or "unknown",
                "contract": job_offer_contract or "unknown",
                "status": "O"
            }
        else:
            bu_output = await self.browser_use_agent.run_info_task(self.json_registry.get_job_board_registry("example"),
                                                                    url, self.web_navigator.browser)
            print(bu_output)

    async def apply(self, url: str, resume_path: str) -> str:
        """This method will apply the job offer"""

        if not self.web_navigator.page:
            await self.set_up()

        # Get the name of the job board from the url
        job_board = get_domain_root(url)

        # Check if the website is already known in the element registry json
        if self.json_registry.check_job_board_exists(job_board):
            # Start to execute every action required
            self.logger.debug("The job board {} already exists".format(job_board))
            for actions in self.json_registry.get_job_board_registry(job_board):
                self.execute_actions(actions)
        else:
            self.logger.debug("The job board {} does not exist".format(job_board))
            bu_output = await self.browser_use_agent.run_apply_task(self.json_registry.get_job_board_registry("example"),
                                                                    url, resume_path, self.web_navigator.browser)
            print(bu_output)

            # Create the global json of the job board and add it to element_registry
            self.json_registry.add_job_board_registry(
                job_board=job_board,
                workflow="apply",
                data=bu_output
            )
            self.logger.info(f"Job board {job_board} added to the apply registry")

            # The json comes with new question to ask the user




