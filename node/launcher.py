import ast
import asyncio
import logging
import os
import shutil
import subprocess
import sys
import tomllib
import traceback
import tracemalloc
from datetime import datetime
import zipfile

from node.core.auxilim_api import AuxilimApi
from node.core.search_offer import SearchOffer
from node.core.asynchronous_jobs import create_windows_scheduled_tasks_node_update, manage_scheduled_task
from node.connectors.linkedin import LinkedinConnector
from node.core.apply_job_offer import ApplyJobOffer
from node.core.web_navigator import WebNavigator
from node.ia.ai_model_management import AiModelManagement
from node.ia.ai_web_analyzer import AIWebAnalyzer
from node.ia.browser_use_wrapper import BrowserUseWrapper
from node.tools.json_registry import JsonRegistry
from node.tools.tools import define_current_format


class Launcher:
    __title__ = 'Auxilim Node'
    __version__ = None
    __author__ = 'Paul Mouget'
    __copyright__ = 'Copyright(C) 2024-%s Paul Mouget' % datetime.today().year

    default_folder = None
    auxilim_default_executable_name = "AuxilimNode.exe"
    auxilim_default_node_update_name = "newRelease.exe"
    auxilim_default_client_update_name = "auxilim_client_release.zip"
    client_default_folder = "windows_client_data"
    client_default_data_folder = "client_data"
    user_data_dir = "cookies"
    auxilim_account = None
    file_format = None
    json_registry = JsonRegistry()
    auxilim_api = None
    linkedin_connector = None
    web_navigator = None
    search_offer = None
    apply_job_offer = None
    ai_model_management = None
    browser_use_agent = None
    ai_web_analyser = None
    update_process_required = False
    logger = None
    action = None
    parameters = None

    @classmethod
    def define_project_version(cls):
        """
        Reads the given pyproject.toml file and returns the project version.
        """
        current_dir = os.path.dirname(__file__)  # dossier du script
        pyproject_path = os.path.abspath(os.path.join(current_dir, "..", "pyproject.toml"))
        with open(pyproject_path, "rb") as f:
            data = tomllib.load(f)

        # Access the [project] section and get the version
        cls.__version__ = data.get("project", {}).get("version")

    @classmethod
    def element_registry_json_synchronisation(cls):
        # This method will check if the user have the latest version of the element registry json at start up
        json_data = cls.auxilim_api.get_element_registry_synchronisation()
        cls.json_registry._save(cls.json_registry.element_registry_path, json_data)
        cls.logger.debug("Successfully updated element registry json.")

    @classmethod
    def prompt_synchronisation(cls):
        # This method will check if the user have the latest version of the element registry json at start up
        cls.auxilim_api.download_prompt_file()
        cls.logger.debug("Successfully updated the prompt file.")

    @classmethod
    def client_update_management(cls):
        # The client will be updated only if the current file is exe
        if cls.file_format == "exe":
            server_client_version = cls.auxilim_api.get_latest_client_version(cls.json_registry.get_node_config('id'))
            if server_client_version != cls.json_registry.get_node_config("version"):
                # Download and unzip the new client release, remove the archive
                cls.logger.debug("The client version is not the latest. This version will be downloaded: " + server_client_version)
                cls.auxilim_api.download_latest_client_version(cls.json_registry.get_node_config('id'), cls.client_default_folder, cls.client_default_data_folder)
                if os.path.isfile(cls.auxilim_default_client_update_name):
                    with zipfile.ZipFile(cls.auxilim_default_client_update_name, 'r') as zip_ref:
                        zip_ref.extractall(os.path.join(cls.client_default_folder, cls.client_default_data_folder))
                    os.remove(cls.auxilim_default_client_update_name)
                else:
                    cls.logger.error("Unable to find the client version after download.")

                # Edit the node config file with the new version
                cls.json_registry.set_user_info("version", server_client_version)
                cls.logger.info('Success to download the new release of the client.')
            else:
                cls.logger.info('The Auxilim client is already in the latest version.')

    @classmethod
    def node_update_management(cls):
        # This function will handle the management of the repo to keep the project updated test
        # If the current file is exe and using Auxilim account, the version of the app will be defined by the exe checksum
        # If the current file is python with no Auxilim account, the version will depend on the pyproject.tom
        # and required a new pull of the repo to update
        if cls.file_format == "py":
            cls.define_project_version()
            cls.logger.debug("The current version of Auxilim Node is: " + cls.__version__)
        else:
            server_node_version = cls.auxilim_api.get_latest_node_version(cls.json_registry.get_node_config('id'))
            if not server_node_version:
                # If the server is down, server_node_version is none and no update can be done
                cls.logger.error("Unable to get the latest version of the Auxilim Node from the server.")
            elif server_node_version != cls.json_registry.get_node_config("version"):
                cls.logger.debug('The node need be updated with this version: ' + server_node_version)
                cls.auxilim_api.download_latest_node_version(cls.json_registry.get_node_config('id'), server_node_version, cls.default_folder, cls.auxilim_default_executable_name)
                cls.json_registry.set_node_config("version", server_node_version)
                cls.update_process_required = True
                cls.logger.info('Success to download the new release of the node.')
                os.remove(cls.auxilim_default_node_update_name)
            else:
                cls.logger.info('The node is up to date with this version: ' + server_node_version)

        # Synchronize the element registry json if the user is user
        if cls.json_registry.get_user_info("role") == "user":
            cls.element_registry_json_synchronisation()
            cls.prompt_synchronisation()

    @classmethod
    async def run_auxilim_routine(cls, action: str, parameters: list):
        # This function will run the routine for an auxilim user
        if action == "search":
            title = parameters[0]
            location = parameters[1]
            search_profile_id = parameters[2]
            search_params = ast.literal_eval(parameters[3])
            await cls.search_offer.search_offer_entry_point(title, location, search_profile_id, search_params.get("radius"), search_params.get("contract"))
        elif action == "apply":
            job_offer_id = parameters[0]
            await cls.apply_job_offer.apply_job_offer_entry_point(job_offer_id)
        else:
            # This means the auxilim module has been started without instructions, start the apply and the search routine
            await cls.search_offer.search_offer_entry_point()
            await cls.apply_job_offer.apply_job_offer_entry_point()

        # Closing the browser
        await cls.web_navigator.close()

    @classmethod
    def system_initialisation(cls):
        # This function will make sure the host system is ready to search and apply for offer
        try:
            # Initialization of the logs
            cls.log_management()

            # Check/Creation of default Auxilim folder
            cls.default_folder = os.getcwd()

            if not os.path.isfile(cls.json_registry.node_config_path):
                cls.logger.debug("The Auxilim Node configuration file does not exist. Creating it.")
                cls.json_registry.init_node_config()

            if not os.path.isfile(cls.json_registry.user_info_path):
                cls.logger.debug("The user info file does not exist. Creating it.")
                cls.json_registry.init_user_info()

            if not os.path.isfile(cls.json_registry.questions_path):
                cls.logger.debug("The questions file does not exist. Creating it.")
                cls.json_registry.init_question()

            # Instantiate the main classes
            cls.ai_web_analyser = AIWebAnalyzer(cls.logger)
            cls.browser_use_agent = BrowserUseWrapper(cls.logger, cls.user_data_dir)
            cls.web_navigator = WebNavigator(cls.user_data_dir, cls.logger, cls.ai_web_analyser)
            cls.linkedin_connector = LinkedinConnector(cls.web_navigator, cls.browser_use_agent, cls.ai_web_analyser, cls.logger)
            cls.search_offer = SearchOffer(cls.logger, cls.web_navigator, cls.linkedin_connector)
            cls.apply_job_offer = ApplyJobOffer(cls.web_navigator, cls.linkedin_connector, cls.logger)
            cls.ai_model_management = AiModelManagement(cls.logger)

            if not os.path.isfile(cls.json_registry.questions_path):
                cls.json_registry.init_question()

            if cls.json_registry.get_node_config('id') == 0:
                cls.json_registry.set_node_config("id", cls.auxilim_api.node_id_creation())

            # define the format (command line or graphical client) by the extension of the file
            cls.file_format = define_current_format()
            #cls.file_format = "exe" # debug only

            # Send a signal to the server that this node is ok
            cls.auxilim_api.daily_server_check(cls.json_registry.get_node_config('id'), cls.json_registry.get_user_info('id'))

            # On the first connection, if the id is 0 and the client did not complete the account creation yet
            # No run since the account creation
            # run on the python command line
            if cls.json_registry.get_user_info("id") == "0":
                if cls.file_format == "py":
                    cls.command_line_account_setup()
                else:
                    cls.logger.debug("The user id not defined. Waiting for the user to create an account with the graphical interface.")
                    cls.logger.debug("The program will exit now.")
                    sys.exit(0)

            # Checking if the user have active profiles, otherwise, unable to search or apply job offers
            if len(cls.json_registry.get_user_info("search_profile").items()) == 0:
                cls.logger.debug("The user have no active profile.)")
                if cls.file_format == "py":
                    print("Vous n'avez aucun profil de recherche actif. Impossible de chercher ou des postuler à des offres d'emploi")
                    print("Pour gérer votyre profils de recherche, lancer la commande 'auxilim search_profile'")
                    sys.exit(0)

            # Check/Creation of the scheduled task
            manage_scheduled_task(cls.json_registry, cls.default_folder, cls.auxilim_default_executable_name, cls.logger)

            # Management of the IA model (start/skip)
            cls.ai_model_management.define_model_management()

            # Management of the update node and client
            cls.node_update_management()
            cls.client_update_management()
            return True
        except Exception:
            cls.logger.error("There has been an error while initialise the system: " + traceback.format_exc())
            cls.logger.debug("The program will be stopped.")
            return False

    @classmethod
    def post_execution_jobs(cls):
        # This method will run every action at the end that require to be made no matter the error before

        # Update the AuxilimNode executable if required
        if cls.update_process_required:
            create_windows_scheduled_tasks_node_update(
                os.path.join(cls.default_folder, cls.auxilim_default_executable_name),
                cls.auxilim_default_node_update_name, cls.default_folder, 5)
            cls.logger.debug("Success to create the update scheduler task")

        # The node might be started from the client for auth purpose and the user info json info has changed
        # The value must come back to none
        if cls.json_registry.get_user_info("node_execution") == 'executed':
            cls.json_registry.set_user_info("node_execution", "none")
            cls.logger.debug("Success to change the auxilimNodeExecution in the user info json file.")

        # Send the log to the server
        auxilim_log_filename = 'auxilim_node_{}_{}.log'.format(cls.json_registry.get_node_config('id'), datetime.now().strftime('%m_%d_%Y_%H_%M_%S'))
        if os.path.isfile(os.path.join('logs', 'auxilim_node.log')):
            shutil.copy(os.path.join('logs', 'auxilim_node.log'), os.path.join('logs', auxilim_log_filename))
            cls.auxilim_api.send_execution_logs(os.path.join('logs', auxilim_log_filename), cls.json_registry.get_node_config('id'))

    @classmethod
    def log_management(cls):
        # Initialisation of global config Auxilim logger
        cls.logger = logging.Logger('Auxilim Node Logger')
        cls.logger.setLevel(logging.DEBUG)
        formatter = logging.Formatter("%(name)s %(asctime)s %(levelname)s %(message)s")

        # Initialisation of the Auxilim logger for console
        handler_console = logging.StreamHandler(sys.stdout)
        handler_console.setFormatter(formatter)

        # Initiation of the Auxilim logger in a file
        if not os.path.exists('logs'):
            os.makedirs('logs')
        handler_log_file = logging.FileHandler(os.path.join('logs', "auxilim_node.log"), mode='w')
        handler_log_file.setLevel(logging.DEBUG)
        handler_log_file.setFormatter(formatter)

        # Adding other handler to the console
        cls.logger.addHandler(handler_log_file)
        cls.logger.addHandler(handler_console)
        cls.logger.addHandler(handler_log_file)
        cls.logger.info("Initialisation of the logger succeed")

        cls.auxilim_api = AuxilimApi(cls.logger)

    @classmethod
    async def run_app(cls, action: str = None, parameters: list = None):
        # This function will make every action for a normal run to search and apply job offers
        cls.action = action
        cls.parameters = parameters

        # Initialisation of the system
        if not cls.system_initialisation():
            cls.post_execution_jobs()
            sys.exit(1)

        # Starting the search and the apply methods
        await cls.run_auxilim_routine(action, parameters)
        cls.post_execution_jobs()

        cls.logger.debug("End of execution.")
        sys.exit(0)

    @classmethod
    def search_profile_management_command_line(cls):
        # This method will allow the user to check, create and delete search profiles from the command line
        print("=== Management des profils de recherche ===")
        print()
        print("Profil(s) de recherche actuels: " + str(cls.json_registry.get_user_info("search_profile")))
        print("Pour ajouter un profil de recherche => taper 'a'")
        print("Pour modifier un profil de recherche => taper 'm'")
        print("Pour supprimer un profil de recherche => taper 's'")
        user_choice = input("> ")
        if user_choice == "a":
            title = input("Titre: ")
            location = input("Lieu: ")
            contract = input("Contrat (all, alternance, fulltime, contract, parttime, temporary): ")
            radius = input("Distance de recherche (défaut 25): ")
            resume_path = input("Nom du CV (doit etre présent dans le dossier 'resume'): ")
            user_experience_title = input("Expérience à mettre en avant: ")
            user_experience_company = input("Entreprise de l'experience: ")
            cls.json_registry.add_search_profile({
                "title": title,
                "location": location,
                "contract": contract,
                "radius": radius,
                "resume_path": resume_path,
                "user_experience_title": user_experience_title,
                "user_experience_company": user_experience_company,
                "status": "O",
                "check_date": "0"
            })

        elif user_choice == "m":
            user_choice = input("Id du profil: ")
            old_profile = cls.json_registry.get_search_profile(user_choice)
            title = input("Titre (actuel {}) :".format(old_profile.get("title")))
            location = input("Lieu (actuel {}) :".format(old_profile.get("location")))
            contract = input("Contrat (all, alternance, fulltime, contract, parttime, temporary) (actuel {}) :".format(old_profile.get("v")))
            radius = input("Distance de recherche (défaut 25) (actuel {}) :".format(old_profile.get("radius")))
            resume_path = input("Nom du CV (doit etre présent dans le dossier 'resume')(actuel {}) :".format(old_profile.get("resume_path")))
            user_experience_title = input("Expérience à mettre en avant: (actuel {}) :".format(old_profile.get("user_experience_title")))
            user_experience_company = input("Entreprise de l'experience: (actuel {}) :".format(old_profile.get("user_experience_company")))
            status = input("statut: (actuel {}) :".format(old_profile.get("status")))
            cls.json_registry.update_search_profile(user_choice, {
                "title": title,
                "location": location,
                "contract": contract,
                "radius": radius,
                "resume_path": resume_path,
                "user_experience_title": user_experience_title,
                "user_experience_company": user_experience_company,
                "status": status,
                "check_date": "0"
            })
        elif user_choice == "s":
            user_choice = input("Id du profil: ")
            cls.json_registry.delete_search_profile(user_choice)
            print("Le profil de recherche a été supprimé")
        else:
            print("Choix non compris")

    @classmethod
    def command_line_account_setup(cls):
        print("=== Gestion de votre compte utilisateur ===")
        user_choice = ("Souhaitez vous modifier votre information de profil ou gérer vos mots de passe?(p/m)?")
        if user_choice == "p":
            name = input("Prénom : ").strip()
            lastname = input("Nom de famille : ").strip()
            mail = input("Adresse mail : ").strip()
            phone_number = input("Numéro de téléphone : ").strip()
            city = input("Ville : ").strip()

            cls.json_registry.set_user_info("id", "1")
            cls.json_registry.set_user_info("name", name)
            cls.json_registry.set_user_info("lastname", lastname)
            cls.json_registry.set_user_info("mail", mail)
            cls.json_registry.set_user_info("phone_number", phone_number)
            cls.json_registry.set_user_info("city", city)
            cls.json_registry.set_user_info("client_log_send_date", "0")
            cls.json_registry.set_user_info("role", "user")
        elif user_choice == "m":
            print("=== Mots de passe enregistrés=== ")
            print("Tous vos mots de passe restent sur votre ordinateur")
            user_indentification = cls.json_registry.get_global_user_info_job_board_identification()
            if user_indentification:
                print(user_indentification)
            else:
                print("Aucun mots de passe enregistré.")

            print("Le seul job board fonctionnel est actuellement linkedin")
            user_choice = input("Voulez vous ajouter un mot de passe ?(o) Modifier un mot de passe ?(m) Quitter?(q)")
            if user_choice == "o":
                login = input("Login/mail Linkedin: ")
                password = input("mot de passe Linkedin: ")
                cls.json_registry.add_user_info_job_board_identification("linkedin")
                cls.json_registry.set_user_info_job_board_identification("linkedin", login, password)
                print("Les mots de passe ont été correctement enregistrés")
            elif user_choice == "m":
                login = input("Login/mail Linkedin: ")
                password = input("mot de passe Linkedin: ")
                cls.json_registry.set_user_info_job_board_identification("linkedin", login, password)
                print("Les mots de passe ont été correctement modifiés")

    @classmethod
    def show_scheduled_task(cls):
        # This method will return the information in user_info about the scheduled task
        return ("Activation of the scheduled task: {0}\n"
                "Interval: {1}\n"
                "execution mode: {2}\n".format(
            cls.json_registry.get_user_info("scheduled_task").get("enabled"),
            cls.json_registry.get_user_info("scheduled_task").get("interval"),
            cls.json_registry.get_user_info("scheduled_task").get("execution_mode")
        ))

    @classmethod
    def manage_command_line_scheduled_task(cls):
        print("Manage command line scheduled task")
        print(cls.show_scheduled_task())
        answer = input("Modify the scheduled task? (y/n): ")
        if answer.lower() == "y":
            scheduled_task_activation = input("Activate the scheduled task (y/n): ")
            scheduled_task_interval = input("Interval of the scheduled task (minutes): ")
            scheduled_task_execution_mode = input("Execution mode of the scheduled task (exe/python): ")
            cls.json_registry.set_user_info("scheduled_task", {
                "enabled": scheduled_task_activation,
                "interval": scheduled_task_interval,
                "execution_mode": scheduled_task_execution_mode
            })
            print("Success to modify the scheduled task.")
            return

    @classmethod
    def command_line_config_management(cls):
        print("Bienvenue dans le management de la configuration globale")
        user_choice = input("Voulez vous consulter ou modifier votre configuration? (c/m)")
        if user_choice == 'c':
            print("Affichage du navigateur: " + str(cls.json_registry.get_node_config('headless')))
            print("Configuration du modèle IA: " + cls.json_registry.get_node_config('model_management'))
        else:
            headless_choice = input("Affichage du navigateur (o/n: ")
            print("Auxilim utilise des modèles IA pour comprendre les pages web, mais il n'est pas obligatoire")
            print("Si vous ne définissez aucun modèle, vous pourrez subir des blocages provisoires.")
            print("local et docker utilise un modèle (ollama) gratuit et open source, mais qui peut altérer les ressources de votre machine.")
            print("Si vous disposez d'une clé api pour OpenAi (payant), vous pouvez la définir dans le fichier .env")
            model_management_choice = input("Configuration du modèle IA: (aucun/local/docker/openai)")
            if headless_choice == 'o':
                cls.json_registry.set_node_config('headless', True)
            else:
                cls.json_registry.set_node_config('headless', False)
            cls.json_registry.set_node_config('model_management', model_management_choice)

    @classmethod
    def check_format_search_command_line(cls, argv):
        if len(argv) < 5:
            print("Il faut au moins les 2 termes de recherche principaux (titre et lieu de la recherche) et l'id du profil")
            return False
        elif argv[5] is not None:
            try:
                value = ast.literal_eval(argv[5])
                if not isinstance(value, dict):
                    print("Le format des options avancées n'est pas correct")
                    return False
                else:
                    return True
            except (ValueError, SyntaxError):
                print("Le format des options avancées n'est pas correct")
                return False
        else:
            return True

    @classmethod
    def check_format_apply_command_line(cls, argv):
        if len(argv) < 4:
            print("Il faut au moins l'id de l'offre d'emploi à rechercher, le job pour et l'id du profil de recherche")
            return False
        else:
            return True

    @classmethod
    def print_version(cls):
        print('%s v%s %s' % (cls.__name__, cls.__version__, cls.__copyright__))

    @classmethod
    def print_search_help(cls):
        print("La recherche permet d'ajouter des offres d'emploi à la base de données personnelle")
        print("Voici le format minimal de la commande")
        print("auxilim search <title> <place> <id profil de recherche>")
        print("Exemple: auxilim search boulanger Nantes 1")
        print('Voici le format pour les options avancées: {"radius": "25", "contract": "all"}')
        print("radius correspond au nombre de kilomètres autour du lieu de recherche")
        print("contract correspond au type de contrat recherché. Solutions possibles:")
        print("tous => all // alternance => alternance // temps plein => fulltime")
        print("temps partiel => parttime // travail temporaire => temporary")
        print('Exemple: auxilim search boulanger Nantes 1 {"radius": "25", "contract": "all"}')

    @classmethod
    def print_apply_help(cls):
        print("La fonction postuler permet d'envoyer une candidature sur un des job boards disponibles")
        print("Il faut préciser l'id du profil de recherche pour savoir quel CV utiliser")
        print("Postuler à une offre d'emploi nécessite de renseigner votre login/mdp du job board")
        print("format auxilim apply <job board> <id profil de recherche> <job_offer_id>")
        print("Exemple: auxilim apply linkedin 1 4337452155")

    @classmethod
    def print_help(cls):
        print('Auxilim is an automation tool to search and apply job offers.')
        print('Create one or more search profile with the title and the location')
        print()
        print('usage: auxilim [--version] <command> [<args>]')
        print()
        print('Use one of this commands:')
        print('auxilim user_info')
        print('auxilim search <job title> <place>')
        print('auxilim apply <job board> <id>')
        print('auxilim update')
        print('auxilim scheduled_task')
        print('auxilim search_profile')
        print('For more information about a command, use:')
        print('auxilim <command> --help')

    @classmethod
    async def main(cls):
        if len(sys.argv) == 1:
            return await cls.run_app()

        if sys.argv[1] == '--help':
            return cls.print_help()

        elif sys.argv[1] == '--version':
            return cls.print_version()

        elif sys.argv[1] == 'search':
            if sys.argv[2] == '--help':
                return cls.print_search_help()
            else:
                if not cls.check_format_search_command_line(sys.argv):
                    return cls.print_search_help()
                else:
                    return await cls.run_app(sys.argv[1], sys.argv[2:])

        elif sys.argv[1] == 'apply':
            if sys.argv[2] == '--help':
                return cls.print_search_help()
            else:
                if not cls.check_format_apply_command_line(sys.argv):
                    return cls.print_apply_help()
                else:
                    return await cls.run_app(sys.argv[1], sys.argv[2:])

        elif sys.argv[1] == 'user_info':
            return cls.command_line_account_setup()

        elif sys.argv[1] == 'config':
            return cls.command_line_config_management()

        elif sys.argv[1] == 'update':
            result = subprocess.run(
                ["git", "pull"],
                capture_output=True,  # capture stdout et stderr
                text=True,  # décode en str au lieu de bytes
                check=True  # lève une exception si erreur
            )
            return print("Logs:\n", result.stdout)

        elif sys.argv[1] == 'scheduled_task':
            return cls.manage_command_line_scheduled_task()

        elif sys.argv[1] == 'search_profile':
            return cls.search_profile_management_command_line()

        else:
            print("Commande inconnue.")
            return cls.print_help()


def main():
    #sys.argv = ["auxilim", "search", "Livreur", "Lille", "1", '{"radius": "25", "contract": "all"}']
    launcher = Launcher()
    coro = launcher.main()
    if coro:
        tracemalloc.start()
        asyncio.run(coro)


if __name__ == '__main__':
    main()
