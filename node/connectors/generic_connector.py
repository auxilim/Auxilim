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

    @staticmethod
    def is_valid_browser_use_output(output) -> bool:
        if not isinstance(output, list):
            return False

        if not output:
            return False

        # Optionnel : vérifier qu'au moins un élément est exploitable
        return any(
            isinstance(step, dict) and step.get("element") is not None
            for step in output
        )

    def execute_actions(self, action: dict) -> str:
        """This method will execute a web action (navigate, click, fill) of a job board"""
        if action["action"] == "click":
            self.browser.click(action)
        elif action["action"] == "fill":
            self.browser.fill(action)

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

            # Check first if the job offer is valid
            if await self.detect_no_job_offer():
                return {
                    "url": url,
                    "title": "unknown",
                    "location": "unknown",
                    "company": "unknown",
                    "salary": "unknown",
                    "description": "unknown",
                    "contract": "unknown",
                    "status" : "E"
                }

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
            if self.is_valid_browser_use_output(bu_output):
                self.json_registry.add_job_board_registry(
                    job_board=job_board,
                    workflow="apply",
                    data=bu_output
                )

                self.logger.info(f"Job board {job_board} added to registry")
            else:
                self.logger.info(f"The output format of browser use was not recognized and the job board cannot be added.")


