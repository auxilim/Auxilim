import datetime
import os.path
import traceback
from typing import Any

from node.core.auxilim_api import AuxilimApi
from node.core.notification_center import show_indeed_otp_notifier, show_linkedin_otp_notifier
from node.tools.job_offer_db import JobOfferDB
from node.tools.json_registry import JsonRegistry


class ApplyJobOffer:
    def __init__(self, web_navigator, linkedin_connector, generic_connector, logger):
        """
        Apply job offers from various job boards
        :param web_navigator: class of the web navigator that access job boards
        :param linkedin_connector: class of the LinkedIn connector
        :param logger: instance of the logger
        """
        self.json_registry = JsonRegistry()
        self.web_navigator = web_navigator
        self.logger = logger
        self.linkedin_connector = linkedin_connector
        self.generic_connector = generic_connector
        self.job_offer_db = JobOfferDB()
        self.auxilim_api = AuxilimApi(self.logger)
        self.default_resume_folder = os.path.join(os.getcwd(), 'resume')
        self.stop_thread = None

    def get_search_offer_to_apply(self, node_id: str) -> list[dict[str, Any]]:
        """This method will return the offers to apply, either from the job offer database or from the api server"""
        if self.json_registry.get_user_info("status") == "local":
            return self.job_offer_db.get_open_offers()
        else:
            return self.auxilim_api.get_search_offer_to_apply(node_id)

    def define_job_board_identification_status(self, job_board_provider):
        """
        This function will check if the user has the right condition to start apply job offers
        In the case of an otp is waiting, the account might be blocked if there is too much connexion tries
        # Normal => The user can apply job offers
        # login => The login must be done directly
        # impossible => impossible to apply or login or the user is blocked by otp status
        """
        user_identification = self.json_registry.get_user_info("job_board_identification")
        if job_board_provider == 'linkedin':
            if user_identification.get('linkedin').get('login') == "none" or user_identification.get('linkedin').get('password') == "none":
                self.logger.info("There is no indeed credentials available, unable to apply search offers")
                return "impossible"
        elif job_board_provider == 'indeed':
            if user_identification.get('indeed').get('login') == "none" or user_identification.get('indeed').get('password') == "none":
                self.logger.info("There is no indeed credentials available, unable to apply search offers")
                return "impossible"
        else:
            # This happens when the appliance url is generic
            return "normal"

        if user_identification.get('status') == 'S':
            return "normal"

        # This might be the first connexion for the user and the Indeed credentials might be not valid
        elif user_identification.get('linkedin').get('otp') == 'none':
            return "normal"

        # If the condition is not matched, the node cannot applied job offers
        else:
            self.logger.debug('The job board otp is required and this execution is not started by the client.')
            return "impossible"

    def handle_apply_output(self, appliance_process_output: str, job_offer: dict) -> bool:
        """
        This function will handle the output of the appliance process and update everything to need to be done
        It need to know if the other job offer need to be applied
        """
        self.logger.debug('appliance_process_output: {}'.format(appliance_process_output))
        if "expired" in appliance_process_output:
            self.logger.info("The job offer is expired")
            self.job_offer_db.update_offer_status(job_offer.get('id'), 'I')
            keep_going = True
        elif "external" in appliance_process_output:
            self.logger.info("The job offer is external, the job baord will be set as other")
            self.job_offer_db.update_offer_job_board(job_offer.get('id'), 'other')
        elif "Des réponses sont manquantes" in appliance_process_output:
            self.logger.info("The job status will be set to W")
            self.job_offer_db.update_offer_status(job_offer.get('id'), 'W')
            self.json_registry.set_user_info_job_board_identification(job_offer.get('job_board'), 'status', 'S')
            keep_going = True
        elif "Une erreur s'est produit lors de la réponse aux questions" in appliance_process_output or "Un problème s'est produite dans define_apply_step" or "error" in appliance_process_output:
            self.logger.info("The job status will be set to E")
            self.job_offer_db.update_offer_status(job_offer.get('id'), 'E')
            keep_going = True
        elif "Succès du processus d'envoi de candidature" in appliance_process_output:
            self.logger.info("The job status will be set to S")
            self.job_offer_db.update_offer_status(job_offer.get('id'), 'S')
            self.job_offer_db.update_offer_appliance_date(job_offer.get('id'), datetime.now("%Y-%m-%d"))
            self.json_registry.set_user_info_job_board_identification(job_offer.get('job_board'), 'status', 'S')
            keep_going = True
        elif "L'utilisateur n'est pas identifié" in appliance_process_output:
            if 'incorrect_credentials' in appliance_process_output:
                # The status of the job board identification will be set as error
                self.json_registry.set_user_info_job_board_identification(job_offer.get('job_board'), "status", "F")
            elif "captcha" in appliance_process_output:
                self.logger.debug('Success to send a captcha detection report to the server.')
            elif "An otp verification has been detected" in appliance_process_output:
                # Send a notification to the user that it need to complete the otp on the Auxilim app
                if job_offer.get('job_board') == 'indeed':
                    show_indeed_otp_notifier()
                elif job_offer.get('job_board') == 'linkedin':
                    show_linkedin_otp_notifier()
            keep_going = False
        else:
            self.logger.debug('An unexpected issue occurred. See the logs for more details')
            self.logger.info("The job status will be set to E")
            self.job_offer_db.update_offer_status(job_offer.get('id'), 'E')
            self.json_registry.set_user_info_job_board_identification(job_offer.get('job_board'), 'status', 'E')
            keep_going = True

        return keep_going

    def synchronize_job_offer_missing_question(self):
        """
        Synchronise les offres d'emploi en statut 'W' avec les questions du fichier questions.json.
        - Si toutes les questions manquantes ont désormais une réponse (user_answer != "none"),
          alors l'offre passe en statut 'O' et missing_question devient NULL.
        """

        # 1️⃣ Récupérer toutes les offres avec status = 'W'
        waiting_offers = self.job_offer_db.get_waiting_status_offer()
        self.logger.debug('This is the size of the list of job offers in waiting status: {}'.format(len(waiting_offers)))

        for job_offer in waiting_offers:
            # No job offer in W status should have no missing answers, but this check is to avoid error
            missing_questions = job_offer.get("missing_question")
            if not missing_questions:
                continue
            else:
                missing_questions = missing_questions.split(';')

            # 3️⃣ Vérifier si toutes ont une réponse
            for q_key in missing_questions:
                q_key = q_key.strip()
                if not q_key:
                    continue

                question_data = self.json_registry.questions_data.get("questions", {}).get(q_key)
                if not question_data:
                    break

                user_answer = question_data.get("user_answer", "none")
                if user_answer != "none" or user_answer is not None:
                    self.job_offer_db.remove_offer_missing_question(job_offer.get("id"), q_key)
                    break

            # Checking if there is any more element in missing_question
            if not self.job_offer_db.get_offer_missing_questions(job_offer.get("id")):
                # Set the job offer to O status
                self.job_offer_db.update_offer_status(job_offer.get("id"), "O")

    def handle_job_offer_info(self, job_offer: dict, job_board: str):
        # This method will check if the offer is valid and register in database
        if self.json_registry.get_user_info("status") != "local":
            self.auxilim_api.update_server_job_offer(job_offer, job_board)

        self.job_offer_db.update_offer_title(job_offer.get("id"), job_offer.get("title"))
        self.job_offer_db.update_offer_location(job_offer.get("id"), job_offer.get("location"))
        self.job_offer_db.update_offer_description(job_offer.get("id"), job_offer.get("description"))
        self.job_offer_db.update_offer_company(job_offer.get("id"), job_offer.get("company"))
        self.job_offer_db.update_offer_job_board(job_offer.get("id"), job_board)
        self.job_offer_db.update_offer_contract(job_offer.get("id"), job_offer.get("contract"))
        self.job_offer_db.update_offer_status(job_offer.get("id"), job_offer.get("status"))
        self.logger.debug("Successfully updated job offer information.")

    async def start_job_offer_info_process(self, job_offer_appliance_instruction: dict):
        # This method will start the appliance process for every job board
        if job_offer_appliance_instruction.get('job_board') == "linkedin":
            return await self.linkedin_connector.get_info(job_offer_appliance_instruction.get("id"))
        else:
            return "The job board is not supported."

    async def start_appliance_process(self, job_offer_appliance_instruction: dict) -> str:
        # This method will start the appliance process for every job board

        # Get the name of the resume path associated with the search profile
        search_profile = self.json_registry.get_search_profile(job_offer_appliance_instruction.get("search_profile_id"))
        if job_offer_appliance_instruction.get("job_board") == "linkedin":
            return await self.linkedin_connector.apply(job_offer_appliance_instruction.get("id"), search_profile.get("resume_path"))
        else:
            return await self.generic_connector.apply(job_offer_appliance_instruction.get("url"), search_profile.get("resume_path"))

    async def apply_job_offer_entry_point(self, job_offer_id: str = None) -> str:
        # This function will ask the server job offers to apply, apply them using the woob modules and return the
        # results to the server. if there is non-technical issue in the process, the return "send_logs" will be true

        # Check if some missing question has been answered and the job offer can be applied again
        self.synchronize_job_offer_missing_question()

        # Get the search offers to apply
        job_offer_appliance_instruction_list = self.get_search_offer_to_apply(self.json_registry.get_node_config("id"))
        if not job_offer_appliance_instruction_list:
            self.logger.debug("There is no job offer appliance instruction in the list.")
            return "success"
        else:
            self.logger.debug('This is the size of the job offer appliance list: ' + str(len(job_offer_appliance_instruction_list)))

        # Retrieve the informing required to apply the job offer
        # The list of job_offer_appliance_instruction will be concatenated
        for job_offer_appliance_instruction in job_offer_appliance_instruction_list:
            # Checking that the connexion status to the job board is ok before starting to apply job offers
            self.logger.debug("Start to apply this job offer: " + str(job_offer_appliance_instruction.get('id')))
            job_board_identification_status = self.define_job_board_identification_status(job_offer_appliance_instruction.get("job_board"))
            if job_board_identification_status == "impossible":
                return ""

            try:
                # Get to the job offer page to collect the information
                job_offer_info = await self.start_job_offer_info_process(job_offer_appliance_instruction)
                #self.handle_job_offer_info(job_offer_info, job_offer_appliance_instruction.get("job_board"))

                job_offer_apply_output = await self.start_appliance_process(job_offer_appliance_instruction)

                # Start the appliance process if the offer is valid
                if job_offer_info and job_offer_info.get("status") == "O":
                    job_offer_apply_output = await self.start_appliance_process(job_offer_appliance_instruction)
                    continue_loop = self.handle_apply_output(job_offer_apply_output, job_offer_appliance_instruction)

                    if not continue_loop:
                        break

            except Exception:
                self.logger.error("An error happened during the appliance process: " + traceback.format_exc())
                return "error"

        self.logger.debug('End of the appliance process.')
        return "success"

