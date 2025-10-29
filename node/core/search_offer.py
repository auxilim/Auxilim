import json
from datetime import datetime, timedelta, date

from node.core.auxilim_api import AuxilimApi
from node.core.job_spy_search_offer import JobSpySearchOffer
from node.tools.job_offer_db import JobOfferDB
from node.tools.json_registry import JsonRegistry


class SearchOffer:

    def __init__(self, logger, web_navigator, linkedin_connector):
        """
        Search job offers from various job boards
        :param web_navigator: class of the web navigator that access job boards
        :param linkedin_connector: class of the LinkedIn connector
        :param logger: instance of the logger
        """
        self.logger = logger
        self.json_registry = JsonRegistry()
        self.web_navigator = web_navigator
        self.linkedin_connector = linkedin_connector
        self.job_offer_db = JobOfferDB()
        self.auxilim_api = AuxilimApi(self.logger)

    @staticmethod
    def check_job_offer_validity(job_offer):
        # This function will do some checks to make sure the job offer is valid

        # The woob search might be returning an error message
        # This check is to avoid "Not available" indeed job offer links
        if isinstance(job_offer, str):
            return False

        if " " not in str(job_offer['id']) or "None" not in str(job_offer['id']):
            return True
        else:
            return False

    def get_expired_search_profile_ids(self) -> list[str]:
        """
        Get the search profile id whom check date is more than 24 hours from now
        """
        expired_ids = []
        now = datetime.now()
        threshold = now - timedelta(hours=24)

        for profile_id, profile in self.json_registry.get_user_info("search_profile").items():
            date_str = profile.get("check_date")

            try:
                profile_date = datetime.strptime(date_str, "%Y-%m-%d")
            except ValueError:
                continue

            if profile_date < threshold:
                expired_ids.append(profile_id)

        return expired_ids

    def job_list_synchronisation(self, job_list, search_profile, job_board):
        # Start the woob modules to search the job offers
        job_offer_count = 0
        for job in job_list:
            # Check if the required information for this job offer has been found
            if self.check_job_offer_validity(job):
                self.job_offer_db.add_offer(job)

            if self.json_registry.get_user_info("status") != "local":
                if self.check_job_offer_validity(job):
                    self.auxilim_api.create_job_offer(self.json_registry.get_node_config('id'), job, job_board)

                    # Create a job offer appliance instruction associated to the job offer
                    self.auxilim_api.create_job_offer_appliance_instruction(self.json_registry.get_node_config('id'), job, search_profile, job_board)
                    job_offer_count = job_offer_count + 1

        self.logger.debug('The total of job offer created is: ' + str(job_offer_count))

    async def search_offer_entry_point(self):
        """
        This function will check the user_info json to get the search profiles, search job offers on various job boards
        and save them in local database
         """
        user_identification = self.json_registry.get_user_info("job_board_identification")

        # Get the search profiles that required to search job offers
        open_search_profile_id_list = self.get_expired_search_profile_ids()
        self.logger.debug('The total of open search profile list: ' + str(len(open_search_profile_id_list)))
        for open_search_profile_id in open_search_profile_id_list:
            search_profile = self.json_registry.get_search_profile(open_search_profile_id)
            self.logger.debug("Start to process this search profile: " + str(self.json_registry.get_search_profile(open_search_profile_id)))

            # Start the LinkedIn search module
            if user_identification.get('linkedin').get('login') == "none" or user_identification.get('linkedin').get('password') == "none":
                self.logger.debug("There is no linkedin credentials for this user, unable to search job offers")
            else:
                jobspy_search_module = JobSpySearchOffer(self.logger, search_profile)
                job_list = jobspy_search_module.job_spy_search_offer("linkedin")
                linkedin_job_list = await self.linkedin_connector.search(
                                                search_profile.get('title'),
                                                search_profile.get('location'),
                                                search_profile.get('contract'),
                                                search_profile.get('radius'))
                #self.job_list_synchronisation(linkedin_job_list, search_profile, "linkedin")

                # Job Spy will be used as backup way to search job offers
                if len(linkedin_job_list) == 0:
                    jobspy_search_module = JobSpySearchOffer(self.logger, search_profile)
                    job_list = jobspy_search_module.job_spy_search_offer("linkedin")
                    self.job_list_synchronisation(job_list, search_profile, "linkedin")

            # Update the search profile check date
            search_profile["check_date"] = date.today().strftime("%Y-%m-%d")
            self.json_registry.update_search_profile(open_search_profile_id, search_profile)

        self.logger.debug('End of search offer process')
