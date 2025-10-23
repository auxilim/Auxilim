import hashlib
import os
import platform
from datetime import date

import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry
from json import JSONDecodeError

auxilim_base_url = "https://api.auxilim.fr/"


def get_search_offer_to_apply(node_id):
    # Get the search offers to apply
    parameter = {"nodeId": node_id}
    return send_http_get_request("get_job_offer_appliance_instruction", parameter)


def increment_captcha_detection(node_id):
    # Send a request to the server to warn that a captcha has been detected on this node
    parameter = {"nodeId": node_id}
    send_http_post_request("increment_captcha_detection", parameter)


def get_search_profile(search_profile_id):
    # This function will send a request to the server to get the information on the search profile
    parameter = {"searchProfileId": search_profile_id}
    return send_http_get_request("get_search_profile_from_id", parameter)


def get_question_user_from_question_template(appliance_question_id, user_id):
    # This function will send a request to the server to get the user answer of an appliance question
    parameter = {"applianceQuestionId": appliance_question_id,
                 "userId": user_id}
    return send_http_get_request("get_appliance_question_user_from_question_template", parameter)


def get_appliance_question_template_from_id(appliance_question_id):
    # This function will return the template question from the text
    parameter = {"applianceQuestionTemplateId": appliance_question_id}
    response = send_http_get_request("get_appliance_question_from_id", parameter)
    return response


def set_job_board_otp_from_user_id(user_id, otp, job_board_provider):
    # This function will return the template question from the text
    parameter = {"userId": user_id,
                 "otp": otp,
                 "jobBoardProvider": job_board_provider}
    return send_http_post_request("set_otp_from_user_id", parameter)


def get_job_board_otp_from_user_id(user_id, job_board_provider):
    # This function will return the template question from the text
    parameter = {"userId": user_id,
                 "jobBoardProvider": job_board_provider}
    return send_http_get_request("get_otp_from_user_id", parameter)


def increment_appliance_monitoring_value(job_offer_appliance_status, node_id):
    # This function will update the counter of the appliance instruction results
    parameter = {"nodeId": node_id,
                 "value": job_offer_appliance_status}
    return send_http_get_request("increment_appliance_monitoring_value", parameter)


def send_question_user(user_id, question_template_id):
    # This function will send a request to the server to create/update a user answer to an appliance question
    parameter = {"applianceQuestionId": question_template_id,
                 "completed": "false",
                 "userAnswer": "None",
                 "userId": user_id}
    return send_http_post_request("save_appliance_question_user", parameter)


def send_question_template(appliance_question):
    # This function will send a request to the server to create/update an appliance question template
    answerProposition = appliance_question.get('answer_proposition')
    if len(answerProposition) == 0:
        answerProposition = "None"
    parameter = {"answerProposition": answerProposition,
                 "optional": "true",
                 "questionText": appliance_question.get('text'),
                 "questionType": appliance_question.get('type')}
    response = send_http_post_request("save_appliance_question_template", parameter)
    return response


def get_appliance_question_template_from_text(appliance_question_text):
    # This function will return the template question from the text
    parameter = {"applianceQuestionText": appliance_question_text}
    response = send_http_get_request("get_appliance_question_template_from_text", parameter)
    return response


def update_job_offer_appliance_instruction(appliance_instruction):
    # Send back the result to the server and update the search profile
    parameter = {"jobOfferApplianceInstructionId": appliance_instruction["id"],
                 "status": appliance_instruction["jobOfferApplianceStatus"],
                 "lastApplyTryDate": date.today(),
                 "missingUserData": "",
                 }
    send_http_post_request("update_job_offer_appliance_instruction", parameter)


def get_latest_node_version(node_id):
    parameter = {"nodeId": node_id}
    return send_http_get_request_text("get_latest_update_node_version", parameter)


def get_latest_client_version(node_id):
    # This function will return the latest version of the Auxilim client
    # Since the version of the flutter client need to be this format x.x.x, only response.text is returned
    parameter = {"nodeId": node_id}
    return send_http_get_request_text("get_latest_update_client_version", parameter)


def get_current_node_version(md5sum):
    parameter = {"md5sum": md5sum}
    return send_http_get_request_text("get_current_node_version", parameter)


def download_latest_node_version(node_id, node_version, default_folder, executable_name):
    parameter = {"nodeId": node_id,
                 "nodeVersion": node_version}
    download_auxilim_node_update('download_latest_update_node_version', os.path.join(default_folder, executable_name), parameter)


def download_latest_client_version(node_id, default_folder, executable_name):
    parameter = {"nodeId": node_id}
    download_auxilim_node_update('download_latest_update_windows_client_version', os.path.join(default_folder, executable_name), parameter)


def node_id_creation():
    # This function will be started only once at the first execution
    # Ask the server for a new unique node id
    parameter = {
        "hostName": platform.node(),
    }
    return send_http_get_request("generate_new_node_id", parameter)


def download_search_profile_resume(search_profile, resume_path):
    # This function will download the resume for the search profile given as parameter
    parameter = {
        "searchProfileId": search_profile['id']
    }
    download_resume("download_search_profile_resume", parameter, resume_path)


def update_job_board_identification_status(user_info, status, job_board_provider):
    # This method will send a request to update the indeed_connexion for this user
    parameter = {
        "userId": user_info['id'],
        "status": status,
        "jobBoardProvider": job_board_provider
    }
    send_http_post_request("update_job_board_identification", parameter)


def update_server_job_offer(job_offer: dict, job_board_provider):
    # Send back the result to the server and update the search profile
    parameter = {"jobOfferId": job_offer.get("id"),
                 "jobOfferTitle": job_offer.get("title"),
                 "jobOfferLocation": job_offer.get("location"),
                 "applyManner": job_board_provider,
                 "salary": job_offer.get("salary"),
                 "company": job_offer.get("company"),
                 "description": job_offer.get("description"),
                 "jobOfferStatus": 'O'
                 }
    send_http_post_request("update_job_offer", parameter)


def send_http_get_request_text(api_end_point, parameter):
    # This function will be used to send get request
    try:
        session = requests.Session()
        retry = Retry(connect=3, backoff_factor=1)
        adapter = HTTPAdapter(max_retries=retry)
        session.mount('http://', adapter)
        session.mount('https://', adapter)
        response = session.get(auxilim_base_url + api_end_point, params=parameter, timeout=5)
        session.close()
        return response.text
    except JSONDecodeError as e:
        return None


def send_http_get_request(api_end_point, parameter):
    # This function will be used to send get request
    try:
        session = requests.Session()
        retry = Retry(connect=3, backoff_factor=1)
        adapter = HTTPAdapter(max_retries=retry)
        session.mount('http://', adapter)
        session.mount('https://', adapter)
        response = session.get(auxilim_base_url + api_end_point, params=parameter, timeout=5)
        session.close()
        return response.json()
    except JSONDecodeError as e:
        return None


def send_http_post_request(api_end_point, parameter, data=None):
    # This function will be used to send get request
    session = requests.Session()
    retry = Retry(connect=3, backoff_factor=1)
    adapter = HTTPAdapter(max_retries=retry)
    session.mount('http://', adapter)
    session.mount('https://', adapter)
    response = session.post(auxilim_base_url + api_end_point, data=data, params=parameter, timeout=5)
    session.close()
    try:
        if response.json() is not None:
            return response.json()
    except:
        return None


def send_execution_logs(file_path, node_id):
    # This function will send the logs to the server
    try:
        with open(file_path, "rb") as file:
            files = {'file': file}
            parameter = {'nodeId': str(node_id)}
            return requests.post(auxilim_base_url + "upload_node_log_file", files=files, params=parameter, timeout=5)
    except TimeoutError:
        pass


def upload_browser_error_report(path, error_message, job_offer_id):
    for root, dirs, files in os.walk(path):
        for file_path in files:
            with open(os.path.join(root, file_path), "rb") as file:
                files = {'file': file}
                parameter = {'errorMessage': error_message, 'jobOfferId': job_offer_id}
                requests.post(auxilim_base_url + "upload_browser_error_report", files=files, params=parameter,timeout=5)

def download_auxilim_node_update(api_end_point, path, parameter):
    r = requests.get(auxilim_base_url + api_end_point, allow_redirects=True, params=parameter, timeout=5)
    open(path, 'wb').write(r.content)


def download_resume(url, parameter, path):
    r = requests.get(auxilim_base_url + url, allow_redirects=True, params=parameter, timeout=5)
    open(path, 'wb').write(r.content)


def get_user_info(user_id):
    # This function will send a request to the server to get the information on the user
    parameter = {"userId": user_id}
    return send_http_get_request("get_user_info_from_id", parameter)

def get_identification_from_id(user_id):
    # This function will send a request to get the search profile that need to do the research
    parameter = {"userId": user_id}
    return send_http_get_request("get_identification_from_id", parameter)


def get_search_profile_to_research(node_id):
    # This function will send a request to get the search profile that need to do the research
    parameter = {"nodeId": node_id}
    return send_http_get_request("request_research_search_profile", parameter) if not None else []


def create_job_offer(node_id, job_offer, job_board_provider):
    parameter = {"jobOfferId": job_offer['id'],
                 "nodeId": node_id,
                 "jobBoardProvider": job_board_provider
                 }
    send_http_post_request("create_job_offer", parameter)


def create_job_offer_appliance_instruction(node_id, job_offer, search_profile, job_board_provider):
    parameter = {"jobOfferId": job_offer['id'],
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
    send_http_post_request("create_job_offer_appliance_instruction", parameter)


def update_search_profile(search_profile):
    # Send back the result to the server and update the search profile
    parameter = {"id": search_profile["id"],
                 "searchProfileTitle": search_profile["searchProfileTitle"],
                 "searchProfileLocation": search_profile["searchProfileLocation"],
                 "searchProfileStatus": search_profile["searchProfileStatus"],
                 "resumePath": search_profile["resumePath"],
                 "userExperienceCompany": search_profile["userExperienceCompany"],
                 "userExperienceTitle": search_profile["userExperienceTitle"],
                 "advancedSearchJson": search_profile["advancedSearchJson"],
                 "checkDate": date.today(),
                 }
    send_http_post_request("update_search_profile", parameter)