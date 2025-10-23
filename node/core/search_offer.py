import json
import os
from datetime import date

from node.connectors.linkedin import LinkedinConnector
from node.core.auxilim_api import get_user_info, \
    get_identification_from_id, create_job_offer, create_job_offer_appliance_instruction, \
    get_search_profile_to_research, update_search_profile
from node.core.job_spy_search_offer import JobSpySearchOffer
from node.tools.job_offer_db import JobOfferDB


class SearchOffer:

    def __init__(self, logger, resume_path, json_registry, web_navigator, ia_agent, linkedin_connector):
        self.logger = logger
        self.resume_path = resume_path
        self.json_registry = json_registry
        self.web_navigator = web_navigator
        self.ia_agent = ia_agent
        self.linkedin_connector = linkedin_connector
        self.job_offer_db = JobOfferDB()

    def check_job_offer_validity(self, job_offer):
        # This function will do some checks to make sure the job offer is valid

        # The woob search might be returning an error message
        # This check is to avoid "Not available" indeed job offer links
        if isinstance(job_offer, str):
            return False

        if " " not in str(job_offer['id']) or "None" not in str(job_offer['id']):
            return True
        else:
            return False

    def job_list_synchronisation(self, job_list, search_profile, job_board_provider):
        # Start the woob modules to search the job offers
        job_offer_count = 0
        for job in job_list:
            # Check if the required information for this job offer has been found
            if self.check_job_offer_validity(job):
                self.job_offer_db.add_offer(job)

            if self.json_registry.get_user_info("status") != "local":
                if self.check_job_offer_validity(job):
                    create_job_offer(self.json_registry.get_node_config('id'), job, job_board_provider)

                    # Create a job offer appliance instruction associated to the job offer
                    create_job_offer_appliance_instruction(self.json_registry.get_node_config('id'), job, search_profile, job_board_provider)
                    job_offer_count = job_offer_count + 1

        self.logger.debug('The total of job offer created is: ' + str(job_offer_count))

    async def search_offer_entry_point(self):
        # This function will ask the server for the search profile in research status, send the search to the job
        # boards and return the result

        # Send a request to the server to get the search profile to treat
        search_profile = get_search_profile_to_research(self.json_registry.get_node_config('id'))
        advanced_search = json.loads(search_profile['advancedSearchJson'])

        if not search_profile:
            self.logger.debug('The search profile list is empty.')
            return 0
        else:
            user_info = get_user_info(search_profile["userId"])
            user_identification = get_identification_from_id(user_info['id'])
            self.logger.debug('This is the user info: ' + str(user_info))
            self.logger.debug('This is the search profile: ' + str(search_profile))

        """if not check_indeed_credentials_validity(user_identification):
            self.logger.debug("There is no indeed credentials for this user, unable to use classic search")
        else:
            indeed_job_list = []
            self.job_list_synchronisation(indeed_job_list, search_profile, "indeed")

            if len(indeed_job_list) == 0:
                jobspy_search_module = JobSpySearchOffer(self.logger, search_profile, user_info, self.woob,
                                                         self.default_resume_folder)
                job_list = jobspy_search_module.job_spy_search_offer("indeed")
                self.job_list_synchronisation(job_list, search_profile, "indeed")"""

        # Start the LinkedIn search module
        if not check_linkedin_credentials_validity(user_identification):
            self.logger.debug("There is no linkedin credentials for this user, unable to use woob search")
        else:
            linkedin_job_list = await self.linkedin_connector.search(search_profile['searchProfileTitle'],
                                             search_profile['searchProfileLocation'],
                                             advanced_search['job_status'],
                                             advanced_search['job_distance'],
                                             user_identification['linkedinLogin'],
                                             user_identification['linkedinPassword'])
            self.job_list_synchronisation(linkedin_job_list, search_profile, "linkedin")

            # Job Spy will be used as backup way to search job offers
            if len(linkedin_job_list) == 0:
                jobspy_search_module = JobSpySearchOffer(self.logger, self.json_registry, search_profile, self.resume_path)
                job_list = jobspy_search_module.job_spy_search_offer("linkedin")
                self.job_list_synchronisation(job_list, search_profile, "linkedin")

        # Send back the result to the server and update the search profile
        search_profile['searchProfileStatus'] = 'O'
        #update_search_profile(search_profile)
        self.logger.debug('Success to update the search profile.')
        return 0
