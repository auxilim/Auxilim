import json
import os.path
import threading
import time
import traceback
from pathlib import Path
from typing import Any

from node.connectors.linkedin import LinkedinConnector
from node.core.auxilim_api import *
from node.core.notification_center import show_indeed_otp_notifier, show_linkedin_otp_notifier
from node.tools.job_offer_db import JobOfferDB


class ApplyJobOffer:

    def __init__(self, json_registry, web_navigator, ia_agent, linkedin_connector, logger, default_folder, auxilim_default_executable_name):
        self.json_registry = json_registry
        self.web_navigator = web_navigator
        self.ia_agent = ia_agent
        self.logger = logger
        self.linkedin_connector = linkedin_connector
        self.default_folder = default_folder
        self.auxilim_default_executable_name = auxilim_default_executable_name
        self.job_offer_db = JobOfferDB()
        self.default_resume_folder = os.path.join(default_folder, 'resume')
        self.stop_thread = None

    def resume_management(self):
        # This function will make sure the resume of the user is stored in local
        if not os.path.isdir(self.default_resume_folder):
            os.mkdir(self.default_resume_folder)

    def get_search_offer_to_apply(self, node_id: str) -> list[dict[str, Any]]:
        # This method will return the offers to apply, either from the job offer database or from the api server
        if self.json_registry.get_user_info("status") == "local":
            return self.job_offer_db.get_open_offers()
        else:
            return get_search_offer_to_apply(node_id)

    def define_job_board_identification_status(self, job_board_provider):
        # This function will check if the user has the right condition to start apply job offers
        # Normal => The user can apply job offers
        # login => The login must be done directly
        # impossible => impossible to apply or login or the user is blocked by otp status
        user_identification = self.json_registry.get_user_info("job_board_identification")
        if job_board_provider == 'linkedin':
            if user_identification.get('linkedin').get('login') == "none" or user_identification.get('linkedin').get('password') == "none":
                self.logger.debug("There is no indeed credentials for this user, unable to apply search offers")
                return "impossible"
        elif job_board_provider == 'indeed':
            if user_identification.get('indeed').get('login') == "none" or user_identification.get('indeed').get('password') == "none":
                self.logger.debug("There is no indeed credentials for this user, unable to apply search offers")
                return "impossible"
        else:
            return "impossible"

        if user_identification.get('status') == 'S':
            return "normal"

        # This might be the first connexion for the user and the Indeed credentials might be not valid
        elif user_identification.get('linkedin').get('otp') == 'none':
            self.logger.debug('There is no otp for this user')
            return "normal"

        # If the condition is not matched, the node cannot applied job offers
        else:
            self.logger.debug('The job board otp is required and this execution is not started by the client.')
            return "impossible"

    def update_identification_status(self, user_info, job_board, identification_status):
        if identification_status and self.json_registry.get_user_info_job_board_identification(job_board, "success") != "S":
            self.logger.debug('The {} identification worked for the user: {}'.format(job_board, str(user_info['id'])))
            self.json_registry.set_user_info_job_board_identification(job_board, "status", "S")

        elif not identification_status and user_info[job_board + 'Identification'] == "S":
            self.json_registry.set_user_info_job_board_identification(job_board, "status", "F")

    def handle_apply_output(self, job_offer_apply_output, user_info, job_offer_appliance_instruction, job_board):
        # This function will handle the output and update everything to need to be done
        # It need to know if the other job offer need to be applied
        if "Impossible de postuler à l'offre" in job_offer_apply_output:
            job_offer_appliance_instruction['jobOfferApplianceStatus'] = 'I'
            self.update_job_offer_appliance_instruction(job_offer_appliance_instruction)
            # Unable to know if the user is identified
            return True
        elif "Des réponses sont manquantes" in job_offer_apply_output:
            job_offer_appliance_instruction['jobOfferApplianceStatus'] = 'W'
            identification_success = True
            keep_going = True
        elif "Une erreur s'est produit lors de la réponse aux questions" in job_offer_apply_output:
            job_offer_appliance_instruction['jobOfferApplianceStatus'] = 'E'
            self.send_logs = True
            identification_success = True
            keep_going = True
        elif "Succès du processus d'envoi de candidature" in job_offer_apply_output:
            job_offer_appliance_instruction['jobOfferApplianceStatus'] = 'S'
            identification_success = True
            keep_going = True
        elif "L'utilisateur n'est pas identifié" in job_offer_apply_output:
            if 'incorrect_credentials' in job_offer_apply_output:
                # The status of the job board identification will be set as error
                self.json_registry.set_user_info_job_board_identification(job_board, "status", "F")
            elif "captcha" in job_offer_apply_output:
                self.logger.debug('Success to send a captcha detection report to the server.')
            elif "An otp verification has been detected" in job_offer_apply_output:
                # Send a notification to the user that it need to complete the otp on the Auxilim app
                if job_board == 'indeed':
                    show_indeed_otp_notifier()
                elif job_board == 'linkedin':
                    show_linkedin_otp_notifier()
            identification_success = False
            keep_going = False
        else:
            self.logger.debug('An unexpected issue occurred. See the logs for more details')
            job_offer_appliance_instruction['jobOfferApplianceStatus'] = 'E'
            self.send_logs = True
            identification_success = True
            keep_going = True

        self.update_identification_status(user_info, job_board, identification_success)
        return keep_going

    def handle_job_offer_info(self, job_offer: dict, job_board: str):
        # This method will check if the offer is valid and register in database
        if self.json_registry.get_user_info("status") != "local":
            update_server_job_offer(job_offer, job_board)

        self.job_offer_db.update_offer_title(job_offer.get("id"), job_offer.get("title"))
        self.job_offer_db.update_offer_location(job_offer.get("id"), job_offer.get("location"))
        self.job_offer_db.update_offer_description(job_offer.get("id"), job_offer.get("description"))
        self.job_offer_db.update_offer_company(job_offer.get("id"), job_offer.get("company"))
        self.job_offer_db.update_offer_job_board(job_offer.get("id"), job_board)
        self.job_offer_db.update_offer_contract(job_offer.get("id"), job_offer.get("contract"))
        self.job_offer_db.update_offer_status(job_offer.get("id"), "O")
        self.logger.debug("Successfully updated job offer information")

    async def start_job_offer_info_process(self, job_offer_appliance_instruction: dict):
        # This method will start the appliance process for every job board
        if job_offer_appliance_instruction['job_board'] == "linkedin":
            return await self.linkedin_connector.get_info(job_offer_appliance_instruction["id"])
        else:
            return "The job board is not supported."

    async def start_appliance_process(self, job_offer_appliance_instruction: dict):
        # This method will start the appliance process for every job board
        if job_offer_appliance_instruction['jobBoardProvider'] == "linkedin":
            return await self.linkedin_connector.apply(job_offer_appliance_instruction["jobOfferId"])
        else:
            return "The job board is not supported."

    async def apply_job_offer_entry_point(self):
        # This function will ask the server job offers to apply, apply them using the woob modules and return the
        # results to the server. if there is non-technical issue in the process, the return "send_logs" will be true

        # Get the search offers to apply
        job_offer_appliance_instruction_list = self.get_search_offer_to_apply(self.json_registry.get_node_config("id"))
        if not job_offer_appliance_instruction_list:
            self.logger.debug("There is no job offer appliance instruction in the list.")
            return "success"
        else:
            self.logger.debug(
                'This is the size of the job offer appliance list: ' + str(len(job_offer_appliance_instruction_list)))

        # Retrieve the informing required to apply the job offer
        # The list of job_offer_appliance_instruction will be concatenated
        for job_offer_appliance_instruction in job_offer_appliance_instruction_list:
            # Checking that the connexion status to the job board is ok before starting to apply job offers
            job_board_identification_status = self.define_job_board_identification_status(job_offer_appliance_instruction.get("job_board"))
            if job_board_identification_status == "impossible":
                return ""

            try:
                # Get to the job offer page to collect the information
                job_offer_info = await self.start_job_offer_info_process(job_offer_appliance_instruction)
                self.handle_job_offer_info(job_offer_info, job_offer_appliance_instruction.get("job_board"))

                # Start the appliance process, the information on the job offer will be collected
                job_offer_apply_output = await self.start_appliance_process(job_offer_appliance_instruction, search_profile, user_identification)
                continue_loop = self.handle_apply_output(job_offer_apply_output, user_info,
                                                         job_offer_appliance_instruction, job_offer_appliance_instruction['jobBoardProvider'])

                if not continue_loop:
                    break

            except Exception:
                self.logger.error("An error happened during the appliance process: " + traceback.format_exc())

        # Synchronize again the storage with the server
        self.logger.debug('End of the appliance process.')

