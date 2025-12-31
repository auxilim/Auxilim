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

    def check_job_offer_validity(self, job_offer):
        # This function will do some checks to make sure the job offer is valid
        if self.job_offer_db.get_offer(job_offer.get("id")) is None:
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

            if date_str == "0":
                # The search profile has been just initiated
                expired_ids.append(profile_id)
            else:
                try:
                    profile_date = datetime.strptime(date_str, "%Y-%m-%d")
                except ValueError:
                    expired_ids.append(profile_id)
                    continue

                if profile_date < threshold:
                    expired_ids.append(profile_id)

        return expired_ids

    def job_list_synchronisation(self, job_list: list, job_board: str, search_profile: dict) -> int:
        # Start the woob modules to search the job offers
        job_offer_count = 0
        for job in job_list:
            # Check if the required information for this job offer has been found
            if self.check_job_offer_validity(job):
                self.logger.info(
                    f"\nNouvelle offre d'emploi :\n"
                    f"ID       : {job['id']}\n"
                    f"Titre    : {job['title'] or 'inconnu'}\n"
                    f"Lieu     : {job['location'] or 'inconnu'}\n"
                )
                job["job_board"] = job_board
                job["status"] = "O"
                job["search_profile_id"] = search_profile.get("id")
                job["created_date"] = datetime.now("%Y-%m-%d")
                self.job_offer_db.add_offer(job)
                job_offer_count = job_offer_count + 1
                """if self.json_registry.get_user_info("status") != "local":
                    self.auxilim_api.create_job_offer(self.json_registry.get_node_config('id'), job, job_board)

                    # Create a job offer appliance instruction associated to the job offer
                    self.auxilim_api.create_job_offer_appliance_instruction(self.json_registry.get_node_config('id'), job, search_profile, job_board)"""

        self.logger.debug('The total of job offer created is: ' + str(job_offer_count))
        return job_offer_count

    async def start_auxilim_linkedin_search(self, title=None, location=None, radius=None, contract=None, search_profile=None) -> int:
        # This method will start the custom auxilim module for search, either with specific terms or search profile
        # The custom module require authentification
        user_identification = self.json_registry.get_user_info("job_board_identification")
        if user_identification.get('linkedin').get('login') == "none" or user_identification.get('linkedin').get(
                'password') == "none":
            self.logger.debug("There is no linkedin credentials for this user, unable to search job offers")
            return 0

        if search_profile is not None:
            linkedin_job_list = await self.linkedin_connector.search(
                                            search_profile.get('title'),
                                            search_profile.get('location'),
                                            search_profile.get('contract'),
                                            search_profile.get('radius'))
        else:
            linkedin_job_list = await self.linkedin_connector.search(title, location, contract, radius)

        return self.job_list_synchronisation(linkedin_job_list, "linkedin")

    async def start_linkedin_search(self, title: str, location: str, search_profile: dict, radius=None, contract=None):
        # This method will start the LinkedIn search modules, either with specific terms or search profile
        """if search_profile is not None:
            results = await self.start_auxilim_linkedin_search(search_profile=search_profile)
        else:
            results = await self.start_auxilim_linkedin_search(title=title, location=location, radius=radius, contract=contract, search_profile=None)"""
        jobspy_search_module = JobSpySearchOffer(self.logger, title=title, location=location, radius=radius)
        job_list = jobspy_search_module.job_spy_search_offer("linkedin")
        self.job_list_synchronisation(job_list, "linkedin", search_profile)

    async def search_offer_entry_point(self, title: str = None, location: str = None, search_profile_id: str = None, radius: str = None, contract: str = None):
        """
        This function will check the user_info json to get the search profiles, search job offers on various job boards
        and save them in local database
         """
        if title is not None:
            self.logger.debug('Start the specific terms search module')
            search_profile = self.json_registry.get_search_profile(search_profile_id)
            await self.start_linkedin_search(title, location, search_profile, radius, contract)
        else:
            self.logger.debug('Start of the generic search module')

            # Get the search profiles that required to search job offers
            open_search_profile_id_list = self.get_expired_search_profile_ids()
            self.logger.debug('The total of open search profile list: ' + str(len(open_search_profile_id_list)))
            for open_search_profile_id in open_search_profile_id_list:
                search_profile = self.json_registry.get_search_profile(open_search_profile_id)
                self.logger.debug("Start to process this search profile: " + str(self.json_registry.get_search_profile(open_search_profile_id)))

                await self.start_linkedin_search(search_profile.get("title"), search_profile.get("location"),
                                                 search_profile, search_profile.get("radius"), search_profile.get("contract"))

                # Update the search profile check date
                search_profile["check_date"] = date.today().strftime("%Y-%m-%d")
                self.json_registry.update_search_profile(open_search_profile_id, search_profile)

        self.logger.debug('End of search offer process')
