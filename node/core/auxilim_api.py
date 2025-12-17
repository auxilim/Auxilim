import os
import platform
from datetime import date

import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry
from json import JSONDecodeError
from node.core.errors import AuxilimErrorManagement


class AuxilimApi:
    def __init__(self, logger):
        self.auxilim_base_url = "https://api.auxilim.fr/"
        self.logger = logger
        self.error_handler = AuxilimErrorManagement()
        AuxilimErrorManagement.set_logger(self.logger)
        AuxilimErrorManagement.set_auxilim_api(self)

    # ---------------------------------------
    # BASIC API GRUD USAGE
    # ---------------------------------------

    def download_auxilim_node_update(self, api_end_point, path, parameter):
        r = requests.get(self.auxilim_base_url + api_end_point, allow_redirects=True, params=parameter, timeout=5)
        open(path, 'wb').write(r.content)

    def send_http_get_request_text(self, api_end_point, parameter):
        # This function will be used to send get request
        try:
            session = requests.Session()
            retry = Retry(connect=3, backoff_factor=1)
            adapter = HTTPAdapter(max_retries=retry)
            session.mount('http://', adapter)
            session.mount('https://', adapter)
            response = session.get(self.auxilim_base_url + api_end_point, params=parameter, timeout=5)
            session.close()
            return response.text
        except JSONDecodeError as e:
            return None

    def send_http_get_request(self, api_end_point, parameter):
        # This function will be used to send get request
        try:
            session = requests.Session()
            retry = Retry(connect=3, backoff_factor=1)
            adapter = HTTPAdapter(max_retries=retry)
            session.mount('http://', adapter)
            session.mount('https://', adapter)
            response = session.get(self.auxilim_base_url + api_end_point, params=parameter, timeout=5)
            session.close()
            return response.json()
        except JSONDecodeError as e:
            return None

    def send_http_post_request(self, api_end_point, parameter, data=None):
        # This function will be used to send get request
        session = requests.Session()
        retry = Retry(connect=3, backoff_factor=1)
        adapter = HTTPAdapter(max_retries=retry)
        session.mount('http://', adapter)
        session.mount('https://', adapter)
        response = session.post(self.auxilim_base_url + api_end_point, data=data, params=parameter, timeout=5)
        session.close()
        try:
            if response.json() is not None:
                return response.json()
        except:
            return None

    # ---------------------------------------
    # AUXILIM API COMMUNICATION
    # ---------------------------------------
    @AuxilimErrorManagement.safe_api_action("get_search_offer_to_apply")
    def get_search_offer_to_apply(self, node_id):
        parameter = {"nodeId": node_id}
        return self.send_http_get_request("get_job_offer_appliance_instruction", parameter)

    @AuxilimErrorManagement.safe_api_action("get_element_registry_synchronisation")
    def get_element_registry_synchronisation(self):
        results = requests.get(self.auxilim_base_url + "element_registry_json_synchronisation", allow_redirects=True, timeout=5)
        return results.json()

    @AuxilimErrorManagement.safe_api_action("daily_server_check")
    def daily_server_check(self, node_id: int, user_id = None):
        parameter = {
            "nodeId": node_id,
            "userId": user_id if user_id else "None"
        }
        self.send_http_post_request("daily_node_check", parameter)

    @AuxilimErrorManagement.safe_api_action("send_execution_logs")
    def send_execution_logs(self, file_path, node_id):
        # This function will send the logs to the server
        with open(file_path, "rb") as file:
            files = {'file': file}
            parameter = {'nodeId': str(node_id)}
            return requests.post(self.auxilim_base_url + "upload_node_log_file", files=files, params=parameter, timeout=5)

    @AuxilimErrorManagement.safe_api_action("send_error_logs")
    def send_error_logs(self, file_path, error_message, element_registry, job_offer_id):
        # This function will send the logs to the server
        with open(file_path, "rb") as file:
            files = {'file': file}
            parameter = {'errorMessage': error_message,
                         'registryElement': element_registry,
                         'jobOfferId': job_offer_id}
            return requests.post(self.auxilim_base_url + "upload_browser_error_report", files=files, params=parameter, timeout=5)

    @AuxilimErrorManagement.safe_api_action("increment_captcha_detection")
    def increment_captcha_detection(self, node_id):
        parameter = {"nodeId": node_id}
        self.send_http_post_request("increment_captcha_detection", parameter)

    @AuxilimErrorManagement.safe_api_action("get_search_profile")
    def get_search_profile(self, search_profile_id):
        parameter = {"searchProfileId": search_profile_id}
        return self.send_http_get_request("get_search_profile_from_id", parameter)

    @AuxilimErrorManagement.safe_api_action("get_question_user_from_question_template")
    def get_question_user_from_question_template(self, appliance_question_id, user_id):
        parameter = {"applianceQuestionId": appliance_question_id, "userId": user_id}
        return self.send_http_get_request("get_appliance_question_user_from_question_template", parameter)

    @AuxilimErrorManagement.safe_api_action("get_appliance_question_template_from_id")
    def get_appliance_question_template_from_id(self, appliance_question_id):
        parameter = {"applianceQuestionTemplateId": appliance_question_id}
        return self.send_http_get_request("get_appliance_question_from_id", parameter)

    @AuxilimErrorManagement.safe_api_action("set_job_board_otp_from_user_id")
    def set_job_board_otp_from_user_id(self, user_id, otp, job_board_provider):
        parameter = {"userId": user_id, "otp": otp, "jobBoardProvider": job_board_provider}
        return self.send_http_post_request("set_otp_from_user_id", parameter)

    @AuxilimErrorManagement.safe_api_action("get_job_board_otp_from_user_id")
    def get_job_board_otp_from_user_id(self, user_id, job_board_provider):
        parameter = {"userId": user_id, "jobBoardProvider": job_board_provider}
        return self.send_http_get_request("get_otp_from_user_id", parameter)

    @AuxilimErrorManagement.safe_api_action("increment_appliance_monitoring_value")
    def increment_appliance_monitoring_value(self, job_offer_appliance_status, node_id):
        parameter = {"nodeId": node_id, "value": job_offer_appliance_status}
        return self.send_http_get_request("increment_appliance_monitoring_value", parameter)

    @AuxilimErrorManagement.safe_api_action("send_question_user")
    def send_question_user(self, user_id, question_template_id):
        parameter = {
            "applianceQuestionId": question_template_id,
            "completed": "false",
            "userAnswer": "None",
            "userId": user_id
        }
        return self.send_http_post_request("save_appliance_question_user", parameter)

    @AuxilimErrorManagement.safe_api_action("send_question_template")
    def send_question_template(self, appliance_question):
        answerProposition = appliance_question.get('answer_proposition') or "None"
        parameter = {
            "answerProposition": answerProposition,
            "optional": "true",
            "questionText": appliance_question.get('text'),
            "questionType": appliance_question.get('type')
        }
        return self.send_http_post_request("save_appliance_question_template", parameter)

    @AuxilimErrorManagement.safe_api_action("get_appliance_question_template_from_text")
    def get_appliance_question_template_from_text(self, appliance_question_text):
        parameter = {"applianceQuestionText": appliance_question_text}
        return self.send_http_get_request("get_appliance_question_template_from_text", parameter)

    @AuxilimErrorManagement.safe_api_action("update_job_offer_appliance_instruction")
    def update_job_offer_appliance_instruction(self, appliance_instruction):
        parameter = {
            "jobOfferApplianceInstructionId": appliance_instruction["id"],
            "status": appliance_instruction["jobOfferApplianceStatus"],
            "lastApplyTryDate": date.today(),
            "missingUserData": "",
        }
        self.send_http_post_request("update_job_offer_appliance_instruction", parameter)

    @AuxilimErrorManagement.safe_api_action("get_latest_node_version")
    def get_latest_node_version(self, node_id):
        parameter = {"nodeId": node_id}
        return self.send_http_get_request_text("get_latest_update_node_version", parameter)

    @AuxilimErrorManagement.safe_api_action("get_latest_client_version")
    def get_latest_client_version(self, node_id):
        parameter = {"nodeId": node_id}
        return self.send_http_get_request_text("get_latest_update_client_version", parameter)

    @AuxilimErrorManagement.safe_api_action("get_current_node_version")
    def get_current_node_version(self, md5sum):
        parameter = {"md5sum": md5sum}
        return self.send_http_get_request_text("get_current_node_version", parameter)

    @AuxilimErrorManagement.safe_api_action("download_latest_node_version")
    def download_latest_node_version(self, release_name: str):
        api_url = f"https://api.github.com/repos/auxilim/auxilim/releases/latest"
        r = requests.get(api_url, timeout=10)
        r.raise_for_status()
        release = r.json()
        assets = release.get("assets", [])
        exe_asset = None
        for asset in assets:
            if asset.get("name") == "AuxilimNode.exe":
                exe_asset = asset
                break

        if exe_asset is None:
            raise FileNotFoundError("L'asset 'AuxilimNode.exe' n'existe pas dans cette release.")

        download_url = exe_asset["browser_download_url"]
        resp = requests.get(download_url, stream=True)
        resp.raise_for_status()

        with open(release_name, "wb") as f:
            for chunk in resp.iter_content(chunk_size=8192):
                if chunk:
                    f.write(chunk)

        self.logger.info("Successfully downloaded latest node version.")

    @AuxilimErrorManagement.safe_api_action("download_latest_client_version")
    def download_latest_client_version(self, release_name: str):
        api_url = f"https://api.github.com/repos/auxilim/auxilim/releases/latest"
        r = requests.get(api_url, timeout=10)
        r.raise_for_status()
        release = r.json()
        assets = release.get("assets", [])
        exe_asset = None
        for asset in assets:
            if asset.get("name") == release_name:
                exe_asset = asset
                break

        if exe_asset is None:
            raise FileNotFoundError("L'asset 'AuxilimClient.zip' n'existe pas dans cette release.")

        download_url = exe_asset["browser_download_url"]
        resp = requests.get(download_url, stream=True)
        resp.raise_for_status()

        with open(release_name, "wb") as f:
            for chunk in resp.iter_content(chunk_size=8192):
                if chunk:
                    f.write(chunk)

        self.logger.info("Successfully downloaded latest client version.")

    """@AuxilimErrorManagement.safe_api_action("download_latest_client_version")
    def download_latest_client_version(self, node_id, default_folder, executable_name):
        parameter = {"nodeId": node_id}
        self.download_auxilim_node_update(
            'download_latest_update_windows_client_version',
            os.path.join(default_folder, executable_name),
            parameter
        )"""

    @AuxilimErrorManagement.safe_api_action("node_id_creation")
    def node_id_creation(self):
        parameter = {"hostName": platform.node()}
        return self.send_http_get_request("generate_new_node_id", parameter)

    @AuxilimErrorManagement.safe_api_action("download_prompt_file")
    def download_prompt_file(self):
        r = requests.get(self.auxilim_base_url + "download_prompt", allow_redirects=True, timeout=5)
        open("data/prompt.txt", 'wb').write(r.content)

    @AuxilimErrorManagement.safe_api_action("download_search_profile_resume")
    def download_search_profile_resume(self, search_profile, resume_path):
        # This function will download the resume for the search profile given as parameter
        parameter = {
            "searchProfileId": search_profile['id']
        }
        r = requests.get(self.auxilim_base_url + "download_search_profile_resume", allow_redirects=True, params=parameter, timeout=5)
        open(resume_path, 'wb').write(r.content)

    @AuxilimErrorManagement.safe_api_action("update_job_board_identification_status")
    def update_job_board_identification_status(self, user_info, status, job_board_provider):
        parameter = {
            "userId": user_info['id'],
            "status": status,
            "jobBoardProvider": job_board_provider
        }
        self.send_http_post_request("update_job_board_identification", parameter)

    @AuxilimErrorManagement.safe_api_action("update_server_job_offer")
    def update_server_job_offer(self, job_offer: dict, job_board_provider):
        parameter = {
            "jobOfferId": job_offer.get("id"),
            "jobOfferTitle": job_offer.get("title"),
            "jobOfferLocation": job_offer.get("location"),
            "applyManner": job_board_provider,
            "salary": job_offer.get("salary"),
            "company": job_offer.get("company"),
            "description": job_offer.get("description"),
            "jobOfferStatus": 'O'
        }
        self.send_http_post_request("update_job_offer", parameter)

    @AuxilimErrorManagement.safe_api_action("get_user_info")
    def get_user_info(self, user_id):
        parameter = {"userId": user_id}
        return self.send_http_get_request("get_user_info_from_id", parameter)

    @AuxilimErrorManagement.safe_api_action("get_identification_from_id")
    def get_identification_from_id(self, user_id):
        parameter = {"userId": user_id}
        return self.send_http_get_request("get_identification_from_id", parameter)

    @AuxilimErrorManagement.safe_api_action("get_search_profile_to_research")
    def get_search_profile_to_research(self, node_id):
        parameter = {"nodeId": node_id}
        return self.send_http_get_request("request_research_search_profile", parameter) or []

    @AuxilimErrorManagement.safe_api_action("create_job_offer")
    def create_job_offer(self, node_id, job_offer, job_board_provider):
        parameter = {
            "jobOfferId": job_offer['id'],
            "nodeId": node_id,
            "jobBoardProvider": job_board_provider
        }
        self.send_http_post_request("create_job_offer", parameter)

    @AuxilimErrorManagement.safe_api_action("create_job_offer_appliance_instruction")
    def create_job_offer_appliance_instruction(self, node_id, job_offer, search_profile, job_board_provider):
        parameter = {
            "jobOfferId": job_offer['id'],
            "userId": search_profile['userId'],
            "searchProfileId": search_profile['id'],
            "searchProfileStatus": search_profile['searchProfileStatus'],
            "status": "O",
            "lastApplyTryDate": "0",
            "missingUserData": "0",
            "creationDate": date.today(),
            "nodeId": node_id,
            "jobBoardProvider": job_board_provider
        }
        self.send_http_post_request("create_job_offer_appliance_instruction", parameter)

    @AuxilimErrorManagement.safe_api_action("update_search_profile")
    def update_search_profile(self, search_profile):
        parameter = {
            "id": search_profile["id"],
            "searchProfileTitle": search_profile["searchProfileTitle"],
            "searchProfileLocation": search_profile["searchProfileLocation"],
            "searchProfileStatus": search_profile["searchProfileStatus"],
            "resumePath": search_profile["resumePath"],
            "userExperienceCompany": search_profile["userExperienceCompany"],
            "userExperienceTitle": search_profile["userExperienceTitle"],
            "advancedSearchJson": search_profile["advancedSearchJson"],
            "checkDate": date.today(),
        }
        self.send_http_post_request("update_search_profile", parameter)

    @AuxilimErrorManagement.safe_api_action("get_latest_github_repo_tag")
    def get_latest_github_repo_tag(self) -> str:
        # This method wll get the tags of the repo and return the value
        # It will be used to get the latest release version
        url = f"https://api.github.com/repos/auxilim/auxilim/tags"
        r = requests.get(url)
        r.raise_for_status()
        data = r.json()
        return data[0]["name"]
