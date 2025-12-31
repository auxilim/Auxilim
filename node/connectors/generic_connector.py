from node.tools.job_offer_db import JobOfferDB
from node.tools.json_registry import JsonRegistry
from node.tools.tools import generate_strong_password, get_domain_root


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
    
    async def register(self, url) -> str:
        """This methid will create an account with the mail of the user and a random password
        The random password will be stored in the user_info json"""

        #Create the password, take the mail as login
        login = self.json_registry.get_user_info("mail")
        password = generate_strong_password()

        # Get the name of the job board from the url
        job_board = get_domain_root(url)
        
        # Collect the elements for register and execute actions
        login_registry = self.json_registry.get_element(job_board, "login", "register")
        self.execute_actions(login_registry)

        # Register the login and password to the user info json

        # If there is a mail verification to confim the account creation, the account will be set as W
        return "success"

    async def manage_login(self, url: str) -> str:
        """This method will manage the login that might exist or not in an external login
        If the job board have no login section, then it does not need any login method"""
        # Get the name of the job board from the url
        job_board = get_domain_root(url)
        
        job_board_registry = self.json_registry.get_job_board_registry(job_board)

        if job_board_registry.get("account_required", {}) is None:
            self.logger.debug("The job board {} does not need ant login".format(job_board))
            return
        
        # Checking if the user have credentials for this website
        job_board_credentials = self.json_registry.get_user_info_job_board_identification(job_board)
        if not job_board_credentials and not job_board_credentials.get("login") and not job_board_credentials.get("password"):
            # Checking if the user allow to create accounts with his credentials
            if self.json_registry.get_user_info("account_creation"):
                # Register to the website 
                register_output = await self.register(url)
                if register_output != "success":
                    return register_output
            else:
                self.logger.info("The user does not allow the create account on demand.")
                return "impossible to register"
            
        # Login to the website
        login_registry = self.json_registry.get_element(job_board, "login", "login")
        await self.execute_actions(login_registry)
        return "success"
 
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

    async def execute_actions(self, action: dict) -> str:
        """This method will execute a web action (navigate, click, fill) of a job board
        The output can be either:
        - sucess: the action performed successfully
        - missing: a user data is missing to process the action
        - error: a technical error occured during the action"""
        self.logger.debug("Start to process this action: " + str(action))
        if action["action"] == "click":
            if await self.web_navigator.click(action):
                return "sucess"
            else:
                return "error"
        elif action["action"] == "fill":
            # Checking first if the key exists in the user_info json
            user_info_key = self.json_registry.get_user_info(action["answer_type"])
            if user_info_key:
                self.logger.debug("The key {} exists in the user info data json.".format(user_info_key))
                input_text = user_info_key
            elif action["answer_type"] == "question":
                # Retrieve the user answer
                user_answer = self.json_registry.find_question_by_text(action["text"])

                if user_answer == "none":
                    self.logger.debug("Missing answer for this question {}, it will be added to the question database if not exist.".format(question_text))
                    # Adding the questions to the database
                    question_key = self.json_registry.add_question(question_text, question_type, answer_proposition)

                    # Adding the question id to the missing_question field of the job offer
                    self.job_offer_db.add_offer_missing_questions(url, question_key)

                    return "missing"
                else:
                    self.logger.debug("The question is identified and the user already answer it. It will be proceed.")
                    input_text = user_answer
            else:
                self.logger.debug("The key {} does not exist in the user info data json.".format(str(action["answer_type"])))
                self.logger.debug("This element will be set on error.")
                self.json_registry.set_status_registry()
                return "error"
                
            if action["type"] == "text_element":
                # fill the text field
                if await self.web_navigator.fill_text(input_text, element_registry=action):
                    return "success"
                else:
                    return "error"

            elif action["type"] == "select":
                # Fill the select field
                if await self.web_navigator.fill_select(input_text, element_registry=action):
                    return "success"
                else:
                    return "error"

            elif action["type"] == "checkbox":
                # Fill the checkbox field
                if await self.web_navigator.fill_checkbox(input_text, element_registry=action):
                    return "success"
                else:
                    return "error"

        elif action["action"] == "upload":
            if action["type"] == "resume":
                await self.web_navigator.upload_file()
            else:
                self.logger.error("The type of upload is not supported")
                return "error"
        else:
            self.logger.error("Unknown action: " + str(action))
            return "error"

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
                "url": url,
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

    async def start_appliance(self, url: str) -> str:
        """This method will start the job offer appliance, usually by clicking a button"""
        job_board = get_domain_root(url)
        button_element = self.json_registry.get_element(job_board, "info", "apply_button")
        button_text = await self.web_navigator.get_text(element_registry=button_element, required=True)

        if button_text == "":
            self.logger.debug("The text of the appliance button is null, it might not be available")
            return "expired" 
        else:
            self.logger.debug("This is the text inside the appliance start_apply button: " + button_text)
            await self.web_navigator.click(button_element)
            return "success"
    
    async def send_apply(self, job_board: str) -> str:
        """This method will send the job offer appliance, usually by clicking a button"""
        button_element = self.json_registry.get_element(job_board, "apply", "send_apply_button")
        button_text = await self.web_navigator.get_text(element_registry=button_element, required=True)
    
    async def get_apply_confirmation(self, job_board: str) -> bool:
        """This method will get the confirmation message to make sure the appliance process succeed"""
        return True

    async def collect_error_message(self, job_board: str) -> list:
        """This methid will try to collect error message, if none has been found, start ia process"""
        return []

    async def execute_appliance_actions(self, url):
        """"This method will complete the required appliance step (basic information, resume upload, questions)"""
        job_board = get_domain_root(url)
        for actions in self.json_registry.get_job_board_registry(job_board):
                self.execute_actions(actions)

    async def apply(self, url: str, resume_path: str) -> str:
        """
        This method will apply the job offer. This will require those steps:
        - Go to url
        - If the domain does not exists in the element registry json, start ai inpectors to get the required steps for appliance
        - Start the appliance process (otherwise the job offer is expired)
        - Complete the required appliance step (basic information, resume upload, questions)
        - Send the apply 
        - Get the confirmation message that the user successfully send the apply
        - If no confirmation message, gather the error message and start some rescue actions
        """

        if not self.web_navigator.page:
            await self.set_up()

        # Get the name of the job board from the url
        job_board = get_domain_root(url)

        # Check if the website is already known in the element registry json
        if not self.json_registry.check_job_board_exists(job_board):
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


        # Manage the login if needed
        login_output = await self.manage_login(url)
        if login_output != "success":
            self.logger.info("There has been an issue while logging")
            return login_output

        # Go to the job offer url
        await self.web_navigator.go_to(url)

        # Start the appliance
        await self.start_appliance(url)

        # Complete the appliance actions
        appliance_action_output = await self.execute_appliance_actions(url)
        if appliance_action_output != "success":
            return appliance_action_output

        # Send the apply
        await self.start_appliance(job_board)

        # Get the confirmation message
        if await self.get_apply_confirmation(job_board):
            self.logger.info("Success to complete the appliance process")
            return "success"
        else:
            self.logger.info("Unable to confirm that the appliance process is over")
            await self.collect_error_message(job_board)

            # Start browser use to try to finish the job offer
            bu_output = await self.browser_use_agent.run_finish_apply_task(self.json_registry.get_job_board_registry("example"), url, resume_path, self.web_navigator.browser)
            print(bu_output)

