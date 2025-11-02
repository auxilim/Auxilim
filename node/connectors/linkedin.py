import os.path
import re

from browser_use.actor import Element
from playwright.async_api import async_playwright, Locator
from soupsieve.css_types import Selector

from node.ia.ai_web_analyzer import AIWebAnalyzer
from node.tools.json_registry import JsonRegistry
from node.core.web_navigator import WebNavigator, PageQuestions, JobOfferList, JobOffer
from node.ia.browser_use_wrapper import BrowserUseWrapper
from typing import Optional, Dict, Any, List
import functools
from node.tools.tools import minify_html


def logged(func):
    @functools.wraps(func)
    async def wrapper(self, *args, **kwargs):
        if not await self.check_login():
            await self.login()
        return await func(self, *args, **kwargs)
    return wrapper

class LinkedinConnector:
    base_url = "https://www.linkedin.com"
    home_page = base_url + "/feed/"
    login_page = base_url + "/login/fr"
    site = "linkedin"
    login_url = "https://www.linkedin.com/login/fr?fromSignIn=true&trk=guest_homepage-basic_nav-header-signin"

    def __init__(self, web_navigator, browser_use_agent, ai_web_analyzer, logger):
        self.json_registry = JsonRegistry()
        self.browser_use_agent = browser_use_agent
        self.ai_web_analyzer = ai_web_analyzer
        self.web_navigator = web_navigator
        self.resume_path = None
        self.logger = logger
        self.browser = None
        self.apply_format = None

    async def check_login(self) -> bool:
        # This method will check if the user is connected checking if the profile button is visible
        await self.web_navigator.start()
        await self.web_navigator.go_to(self.home_page)

        home_element = self.json_registry.get_element(self.site, "login", "check")
        element = await self.web_navigator.get_element(home_element)
        if element:
            self.logger.debug("The user is logged in")
            return True
        else:
            self.logger.debug("The user is not logged in")
            return False

    async def fill_login_username_field(self):
        login_element = self.json_registry.get_element(self.site, "login", "username_text_field")
        await self.web_navigator.fill_text(self.json_registry.get_user_info("job_board_identification")["linkedin"]["login"], element_registry=login_element)

    async def fill_login_password_field(self):
        password_element = self.json_registry.get_element(self.site, "login", "password_text_field")
        await self.web_navigator.fill_text(self.json_registry.get_user_info("job_board_identification")["linkedin"]["password"], element_registry=password_element)

    async def validate_login_credentials(self):
        button_element = self.json_registry.get_element(self.site, "login", "login_button")
        await self.web_navigator.click(button_element, "login_button")

    async def detect_otp_page(self) -> bool:
        opt_detection_element = self.json_registry.get_element(self.site, "login", "opt_detection")
        return await self.web_navigator.is_visible(opt_detection_element)

    async def fill_otp_field(self):
        otp_field = self.json_registry.get_element(self.site, "login", "otp_field")
        await self.web_navigator.fill_text(self.json_registry.get_user_info("email"), element_registry=otp_field)

    async def validate_otp_page(self):
        otp_button_element = self.json_registry.get_element(self.site, "login", "otp_confirmation_button")
        await self.web_navigator.click(otp_button_element)

    async def login(self):
        await self.web_navigator.go_to(self.login_page)
        await self.fill_login_username_field()
        await self.fill_login_password_field()
        await self.validate_login_credentials()

        if await self.detect_otp_page():
            await self.fill_otp_field()
            await self.validate_otp_page()

        if await self.check_login():
            self.logger.debug("Login to Linkedin successful")
        else:
            self.logger.debug("Login to Linkedin failed")

    def get_search_url(self, job, place, radius, contrat) -> str:
        if contrat != 'all':
            return (self.base_url
                    + "/jobs/search/?currentJobId=4182901021&distance={0}&f_AL=true&f_JT={1}&location={2}&keywords={3}&origin=JOB_SEARCH_PAGE_JOB_FILTER&refresh=true"
            ).format(radius, contrat, place, job)
        else:
            return (self.base_url
                    + "/jobs/search/?currentJobId=4182901021&distance={0}&f_AL=true&location={1}&keywords={2}&origin=JOB_SEARCH_PAGE_JOB_FILTER&refresh=true"
            ).format(radius, place, job)

    def get_job_offer_url(self, job_id: str) -> str:
        return self.base_url + "/jobs/view/{}".format(job_id)

    async def detect_no_job_offer_found(self) -> bool:
        # This method will check if there is no job offer in the result or if there is an error in the way to access it
        no_job_message_element = self.json_registry.get_element(self.site, "search", "no_offer_found")
        return await self.web_navigator.get_text(element_registry=no_job_message_element) != ""

    @staticmethod
    def extract_job_id(url: str) -> str | None | Any:
        """
        Extrait l'ID de l'offre depuis une URL du type '/jobs/view/<job_id>/...'
        """
        match = re.search(r"/jobs/view/(\d+)/", url)
        if match:
            return match.group(1)
        return None

    async def parse_jobs(self) -> Optional[list[Dict]]:
        job_offer_grid_element = self.json_registry.get_element(self.site, "search", "job_offer_grid")
        job_offers_list = await self.web_navigator.get_elements(job_offer_grid_element)
        jobs = []
        for job_offer in job_offers_list:
            job_data = await self.get_search_job_advert_from_element(job_offer)
            if job_data.get("id") is not None:
                jobs.append(job_data)

        self.logger.debug("{} job offers has been found with get_elements.".format(len(jobs)))
        if len(jobs) == 0:
            if await self.detect_no_job_offer_found():
                self.logger.debug("No job offers were found in the user search for {}.".format(self.site))
            else:
                # Trying to get the text with browser_use extract content me
                job_offers_list = await self.web_navigator.extract_job_offer_list()
                for job_offer in job_offers_list.job_offer:
                    job_data = self.get_search_job_advert_from_extracted_content(job_offer)
                    if job_data.get("id") is not None:
                        jobs.append(job_data)
                self.logger.debug("{} job offers has been found with extract_job_offer_list.".format(len(jobs)))

        return jobs

    def get_search_job_advert_from_extracted_content(self, job_offer: JobOffer) -> Optional[Dict]:
        # This method will extract the job offer from a content extract with ia
        return {
            "id": self.extract_job_id(job_offer.href),
            "title": job_offer.title,
            "location": job_offer.location,
        }

    async def get_search_job_advert_from_element(self, job_offer: Element) -> Dict:
        # This method will collect the information on the job offer on the result page
        id_element = self.json_registry.get_element(self.site, "search", "job_offer_id")
        title_element = self.json_registry.get_element(self.site, "search", "job_offer_title")
        location_element = self.json_registry.get_element(self.site, "search", "job_offer_location")

        job_offer_id = self.extract_job_id(await self.web_navigator.get_text(id_element, job_offer))
        job_offer_title = await self.web_navigator.get_text(title_element, job_offer)
        job_offer_location = await self.web_navigator.get_text(location_element, job_offer)

        return {
            "id": job_offer_id,
            "title": job_offer_title,
            "location": job_offer_location,
        }

    async def fill_mail_field(self, mail):
        # Fill email field during apply process
        mail_element = self.json_registry.get_element(self.site, "apply", "email_field")
        current_email_content = await self.web_navigator.get_text(mail_element)
        if current_email_content != mail:
            await self.web_navigator.fill_text(mail, element_registry=mail_element)

    async def fill_country_field(self, country):
        # Select country from dropdown during apply process
        country_element = self.json_registry.get_element(self.site, "apply", "country_dropdown")
        await self.web_navigator.fill_select(country_element, country)

    async def fill_phone_number_field(self, phone_number):
        # Fill phone number field during apply process
        phone_element = self.json_registry.get_element(self.site, "apply", "phone_input")
        current_phone_number = await self.web_navigator.get_text(phone_element)
        if current_phone_number != phone_number:
            await self.web_navigator.fill_text(phone_number, element_registry=phone_element)

    async def click_next_button(self) -> bool:
        # Click confirm/next/send button depending on step
        confirm_element = self.json_registry.get_element(self.site, "apply", "next_button")
        return await self.web_navigator.click(confirm_element)

    async def click_send_apply(self) -> bool:
        # Click confirm/next/send button depending on step
        confirm_element = self.json_registry.get_element(self.site, "apply", "send_apply_button")
        return await self.web_navigator.click(confirm_element)

    async def upload_resume(self, resume_path: str) :
        # Upload resume file if required
        resume_input = self.json_registry.get_element(self.site, "apply", "resume_upload")
        await self.web_navigator.upload_file(resume_input, resume_path)

    async def collect_resume_proposition(self) -> list[Element]:
        # Collect displayed resume propositions (if multiple)
        resume_list_element_registry = self.json_registry.get_element(self.site, "apply", "resume_list")
        return await self.web_navigator.get_elements(resume_list_element_registry)

    async def complete_resume_step(self) -> bool:
        # Ensure the correct resume is uploaded
        resume_list = await self.collect_resume_proposition()
        if len(resume_list) > 0:
            for resume in resume_list:
                # Checking if the resume name is in the text
                if os.path.basename(self.resume_path) in await self.web_navigator.get_text(element=resume):
                    await self.web_navigator.fill_button(element=resume)
                    self.logger.debug("Success to find and select the right resume")
                    return True

        if os.path.exists(self.resume_path):
            await self.upload_resume(self.resume_path)
            self.logger.debug("Resume uploaded.")
            return True
        else:
            self.logger.debug("Unable to find the resume file.")
            return False

    async def get_questions(self) -> list[Element]:
        # Retrieve all question containers in the apply form
        question_element_registry = self.json_registry.get_element(self.site, "apply", "questions_list")
        try:
            return await self.web_navigator.get_elements(question_element_registry)
        except Exception as e:
            self.logger.debug("There has been an error while getting questions: " + str(e))
            return []

    async def fill_questions(self) -> str:
        # Iterate over questions and fill them according to stored answers
        try:
            question_list = await self.get_questions()
            answer_missing = False
            answer_error = False

            for global_question in question_list:
                question_type = await self.web_navigator.get_question_type_from_element(global_question)

                # The question and the answer field must be separated before start to collect the information on the question
                text_question_element, answer_field_element = await self.web_navigator.separate_question_from_answer_field(global_question, "linkedin", question_type)
                question_text = await self.web_navigator.get_text(element=text_question_element)

                if question_type == "button" or question_type == "checkbox" or question_type == "select":
                    answer_proposition = await self.web_navigator.get_answer_proposition_from_element(answer_field_element, question_type)
                else:
                    answer_proposition = "none"

                user_answer = self.json_registry.find_question_by_text(question_text)

                # If this method did not work, there is another method using ia to extract directly the information
                if question_type == "unknown" or question_text == "unknown":
                    self.logger.debug("Unable to identify question type or text with element")

                if user_answer == "none":
                    self.logger.debug("Missing answer for this question {}, it will be added to the question database if not exist.".format(question_text))
                    self.json_registry.add_question(question_text, question_type, answer_proposition)
                    answer_missing = True
                elif user_answer != "None":
                    # For every question, the element that contains the answer field must be located before interact with it
                    if question_type == "text":
                        await self.web_navigator.fill_text(user_answer, element=answer_field_element)
                    elif question_type == "button":
                        await self.web_navigator.fill_button(user_answer, element=answer_field_element)
                        self.logger.debug("Button filled.")
                    elif question_type == "select":
                        await self.web_navigator.fill_select(user_answer, element=answer_field_element)
                        self.logger.debug("Select filled.")
                    elif question_type == "checkbox":
                        await self.web_navigator.fill_checkbox(answer_field_element, user_answer)
                else:
                    answer_missing = True

            if answer_error:
                return "error"
            elif answer_missing:
                return "missing"
            else:
                await self.click_next_button()
                self.logger.debug("Success to click on the next button after the question step")
                return "success"
        except Exception as e:
            self.logger.debug("There has been an error while getting questions: " + str(e))
            return "error"

    async def start_the_appliance_process(self) -> bool:
        # This method will check if the job offer can be applied in LinkedIn and start the process
        button_element = self.json_registry.get_element(self.site, "info", "apply_button")

        # Get the text of the button to check if this job offer can be applied on LinkedIn
        button_text = await self.web_navigator.get_text(button_element)
        if button_text == "Candidature simplifiée":
            self.logger.debug("The job offer can be applied on linkedin.")
            await self.web_navigator.click(button_element)
            self.logger.debug("Success to start the appliance process.")
            return True
        elif "Postuler" in button_text:
            self.logger.debug("The job offer is on an external website.")
            return False
        else:
            self.logger.debug("Unable to determine the job offer appliance process type.")
            return False

    async def complete_short_apply(self) -> bool:
        # This method will complete the short apply format (one page only)
        await self.complete_appliance_process_basic_step()
        await self.complete_resume_step()
        return await self.click_next_button()

    async def complete_appliance_process_basic_step(self):
        #await self.fill_mail_field(self.json_registry.get_user_info("mail"))
        #await self.fill_country_field(self.json_registry.get_user_info('country'))
        await self.fill_phone_number_field(self.json_registry.get_user_info('phone_number'))

    async def define_apply_step(self) -> str:
        # This method will determine the apply step and the format of the apply
        # Get the title of the step
        title_element = self.json_registry.get_element(self.site, "apply", "step_title")
        title = await self.web_navigator.get_text(element_registry=title_element)

        # If the button to send the appliance is directly available, this is a short format apply
        next_button = self.json_registry.get_element(self.site, "apply", "next_button")
        if title == "Coordonnées" and await self.web_navigator.get_text(element_registry=next_button) == "Envoyer la candidature":
            return "short_apply"
        else:
            return title

    async def complete_apply_success_step(self) -> bool:
        # This method will complete the last step and send the appliance
        # Uncheck the follow company checkbox
        follow_company_element = self.json_registry.get_element(self.site, "apply", "follow_company_checkbox")
        self.web_navigator.fill_checkbox(follow_company_element, True)

        return await self.click_next_button()

    async def apply_entry_point(self, job_offer_id: str) -> str:
        # This method will make every action to complete the appliance process
        if not await self.start_the_appliance_process():
            self.logger.error("The job offer cannot be started. His status will be updated.")
            return "invalid"

        # Every step will be detected with the title
        while True:
            step = await self.define_apply_step()
            match step:
                case "short_apply":
                    if await self.complete_short_apply():
                        self.logger.debug("Successfully completed the job offer (short apply).")
                        return "Succès du processus d'envoi de candidature"
                    else:
                        self.logger.error("Unable to complete the job offer (short apply).")
                        return "Impossible d'envoyer la candidature"
                case "Coordonnées":
                    if not await self.complete_appliance_process_basic_step():
                        return "Impossible de valider la partie avec les informations de base"
                case "CV":
                    if not await self.complete_resume_step():
                        return "Impossible de cliquer sur le bouton pour confirmer la partie CV"
                case "Questions supplémentaires":
                    fill_question_output = await self.fill_questions()
                    if fill_question_output == 'success':
                        self.logger.debug("Success to complete the question step")
                    elif fill_question_output == 'missing':
                        self.logger.debug("Missing answer for this question step")
                        return "Des réponses sont manquantes"
                    else:
                        self.logger.debug("A technical error occured on the question step")
                        return "Une erreur s'est produit lors de la réponse aux questions"
                case "Vérifiez votre candidature":
                    # Confirm the appliance process
                    if not await self.complete_apply_success_step():
                        return "Impossible d'envoyer la candidature"
                    else:
                        return "Succès du processus d'envoi de candidature"
                case _:
                    # This situations means the selector for define_apply_step is not right
                    return "Un problème s'est produit dans define_apply_step. Step:" + step

    async def run_agent_ia_agent(self, job, place, radius, contrat, workflow):
        if workflow == "search":
            result = await self.browser_use_agent.run_search_task(self.site, self.get_search_url(job, place, radius, contrat),
                                                                  self.linkedin_login, self.linkedin_password)
        elif workflow == "apply":
            result = await self.browser_use_agent.run_apply_task(self.site)
        else:
            pass
        self.json_registry.format_browser_use_selectors(self.site, workflow, result)

    async def run_ia_html_analysis(self, workflow: str):
        # This method will send the html content of the page and ask the ia to identify the locators
        html_content = await self.web_navigator.get_html()
        mini_content = minify_html(html_content)

        if workflow == "search":
            results = self.ai_web_analyzer.analyze_search_html(self.site, mini_content)
            self.json_registry.format_browser_use_selectors(self.site, "search", results)
        elif workflow == "apply":
            results = self.ai_web_analyzer.analyze_apply_html(self.site, mini_content)
            self.json_registry.format_browser_use_selectors(self.site, "apply", results)
        elif workflow == "info":
            results = self.ai_web_analyzer.analyze_info_html(self.site, mini_content)
            self.json_registry.format_browser_use_selectors(self.site, "info", results)
        else:
            pass

    @logged
    async def search(self, title, location, contrat, radius) -> Optional[Dict[str, Any]]:
        # This method will search job offers according to the user search profile
        await self.web_navigator.go_to(self.home_page)

        jobs = {}
        try:
            if contrat == "all":
                await self.web_navigator.go_to(self.get_search_url(title, location, radius, contrat))
            else:
                if contrat == "alternance":
                    contrat = "I"
                elif contrat == "fulltime":
                    contrat = "F"
                elif contrat == "contract":
                    contrat = "C"
                elif contrat == "parttime":
                    contrat = "P"
                elif contrat == "temporary":
                    contrat = "T"
                await self.web_navigator.go_to(self.get_search_url(title, location, radius, contrat))

            jobs = await self.parse_jobs()

        except Exception as e:
            self.logger.error("An error occurred while searching the job offer: {}".format(e))
            await self.run_ia_html_analysis("search")

        finally:
            await self.web_navigator.close()
            return jobs

    @logged
    async def get_info(self, job_offer_id: str) -> dict[str, Any]:
        # This method will go to page of the job offer and collect the important information
        try:
            #await self.web_navigator.close()
            await self.browser_use_agent.run_info_task(self.site, "https://www.linkedin.com/jobs/view/4319273790/", self.web_navigator.browser)
            await self.web_navigator.go_to(self.get_job_offer_url(job_offer_id))

            title_element = self.json_registry.get_element(self.site, "info", "job_offer_title")
            location_element = self.json_registry.get_element(self.site, "info", "job_offer_location")
            company_element = self.json_registry.get_element(self.site, "info", "job_offer_company")
            salary_element = self.json_registry.get_element(self.site, "info", "job_offer_salary")
            description_element = self.json_registry.get_element(self.site, "info", "job_offer_description")
            contract_element = self.json_registry.get_element(self.site, "info","job_offer_contract")

            job_offer_title = await self.web_navigator.get_text(element_registry=title_element)
            job_offer_location = await self.web_navigator.get_text(element_registry=location_element)
            job_offer_company = await self.web_navigator.get_text(element_registry=company_element)
            job_offer_salary = await self.web_navigator.get_text(element_registry=salary_element)
            job_offer_description = await self.web_navigator.get_text(element_registry=description_element)
            job_offer_contract = await self.web_navigator.get_text(element_registry=contract_element)

            return {
                "id": job_offer_id or "unknown",
                "title": job_offer_title or "unknown",
                "location": job_offer_location or "unknown",
                "company": job_offer_company or "unknown",
                "salary": job_offer_salary or "unknown",
                "description": job_offer_description or "unknown",
                "contract": job_offer_contract or "unknown"
            }

        except Exception as e:
            self.logger.error("Error while apply job : {}".format(e))
            #await self.run_ia_html_analysis("info")
            return "technical_error"

    @logged
    async def apply(self, job_offer_id: str) -> str:
        # This method will apply and collect information on the job offer
        try:
            await self.web_navigator.go_to(self.get_job_offer_url(job_offer_id))
            return await self.apply_entry_point(job_offer_id)
        except Exception as e:
            self.logger.error("Error while apply job : {}".format(e))
            #await self.run_ia_html_analysis("apply")
            return "technical_error"
