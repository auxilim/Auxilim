import asyncio
import inspect
import time

import aiohttp
from openai import RateLimitError
from requests.exceptions import ConnectionError as RequestsConnectionError
from urllib3.exceptions import NewConnectionError, MaxRetryError
from functools import wraps
from node.tools.json_registry import JsonRegistry


class AuxilimErrorManagement(Exception):
    logger = None
    auxilim_api = None
    json_registry = JsonRegistry()

    @staticmethod
    def set_logger(logger):
        AuxilimErrorManagement.logger = logger

    @staticmethod
    def set_auxilim_api(auxilim_api):
        AuxilimErrorManagement.auxilim_api = auxilim_api

    @staticmethod
    def safe_web_action(action_name):
        def decorator(func):
            @wraps(func)
            async def wrapper(self, *args,  **kwargs):
                try:
                    return await func(self, *args, **kwargs)
                except Exception as e:
                    self.logger.error("Unexpected error while safe_web_action on this action: {}".format(action_name), e, exc_info=True)
                    return False
            return wrapper
        return decorator

    @staticmethod
    def safe_web_get_text(action_name):
        def decorator(func):
            @wraps(func)
            async def wrapper(self, *args,  **kwargs):
                try:
                    return await func(self, *args, **kwargs)
                except Exception as e:
                    self.logger.error("Unexpected error while safe_web_action on this action: {}".format(action_name), e, exc_info=True)
                    return "error"
            return wrapper
        return decorator

    @staticmethod
    def safe_ai_action(action_name):
        def decorator(func):
            @wraps(func)
            async def wrapper(self, *args,  **kwargs):
                try:
                    return await func(self, *args, **kwargs)
                except ElementNotFoundError:
                    return None
                except RuntimeError as e:
                    msg = str(e)
                    if "Failed to deserialize params.selector" in msg:
                        self.logger.error("Failed to deserialize params.selector during '%s'", action_name, exc_info=True)

                    # Set the element_registry to error
                    element_registry = args[0] if len(args) > 1 else None
                    self.json_registry.set_status_registry(element_registry.get("key"), "error")
                    return None

                except TimeoutError as e:

                    msg = str(e)
                    if "CDP requests failed or timed out: ax_tree" in msg:
                        # This error occurred because the css selector is too complex or too dynamic
                        self.logger.error("CDP AX-tree timeout during '%s'", action_name, exc_info=True)

                    # Autre timeout générique
                    self.logger.error("Generic timeout during '%s'", action_name)

                    # Set the element_registry to error
                    element_registry = args[0] if len(args) > 1 else None
                    self.json_registry.set_status_registry(element_registry.get("key"), "error")
                    return None
                except RateLimitError as e:
                    self.logger.error("Rate limit exceeded during '%s'", action_name, exc_info=True)
                    time.sleep(1)
                    return await func(self, *args, **kwargs)
                except Exception as e:
                    self.logger.error("Unexpected error while safe_ai_action on this action: {}".format(action_name), e, exc_info=True)

                    # Set the element_registry to error
                    element_registry = args[0] if len(args) > 1 else None
                    self.json_registry.set_status_registry(element_registry.get("key"), "error")

                    return None
            return wrapper
        return decorator

    @staticmethod
    def safe_api_action(action_name):
        """
        Décorateur pour sécuriser les appels à l'API.
        Capture les erreurs réseau, de timeout ou de réponse invalide.
        """

        def decorator(func):
            @wraps(func)
            def wrapper(*args, **kwargs):
                try:
                    result = func(*args, **kwargs)

                    # Si c’est une réponse HTTP (ex: dict avec status ou data)
                    if isinstance(result, dict) and "status" in result:
                        status = result["status"]
                        if status >= 400:
                            raise ValueError(
                                f"Erreur API ({status}) pour '{action_name}' : {result.get('message', 'Inconnue')}")

                    return result

                except asyncio.TimeoutError:
                    AuxilimErrorManagement.logger.error(f"Timeout lors de l'action '{action_name}'.")
                except aiohttp.ClientConnectionError:
                    AuxilimErrorManagement.logger.error(f"Impossible de se connecter à l'API pour '{action_name}'.")
                except aiohttp.ClientResponseError as e:
                    AuxilimErrorManagement.logger.error(f"Erreur HTTP {e.status} pendant '{action_name}': {e.message}")
                except ValueError as e:
                    AuxilimErrorManagement.logger.error(f"Réponse API invalide pour '{action_name}': {e}")
                except (RequestsConnectionError, NewConnectionError, MaxRetryError) as e:
                    AuxilimErrorManagement.logger.error(f"The auxilim api is not reachable for '{action_name}': {e}")
                except Exception as e:
                    AuxilimErrorManagement.logger.error(f"Erreur inattendue pendant '{action_name}': {type(e).__name__}: {e}")

            return wrapper

        return decorator


class ElementNotFoundError(AuxilimErrorManagement):
    """
    Erreur spécifique levée lorsqu'un élément web attendu n'est pas trouvé.
    Envoie automatiquement les logs d'erreur au serveur via Auxilim API.
    """

    def __init__(self, message: str, element_registry: str, job_offer_id: str, log_file_path: str = None):
        super().__init__(message)
        self.message = message
        self.job_offer_id = job_offer_id
        self.log_file_path = log_file_path

        # Si un fichier log est fourni, on l’envoie au serveur
        if log_file_path:
            try:
                if job_offer_id:
                    AuxilimErrorManagement.auxilim_api.send_error_logs(
                        file_path=log_file_path,
                        error_message=message,
                        element_registry=element_registry,
                        job_offer_id=job_offer_id
                    )

                    AuxilimErrorManagement.logger.info(f"Logs envoyés à l’Auxilim API pour l’offre {job_offer_id}")
                else:
                    if job_offer_id:
                        AuxilimErrorManagement.auxilim_api.send_error_logs(
                            file_path=log_file_path,
                            error_message=message,
                            element_registry=element_registry,
                            job_offer_id="login"
                        )

                        AuxilimErrorManagement.logger.info(f"Logs envoyés à l’Auxilim API pour le login")
            except Exception as e:
                AuxilimErrorManagement.logger.error(
                    f"Impossible d’envoyer les logs pour l’offre {job_offer_id} : {e}"
                )


class UserError(AuxilimErrorManagement):
    """Erreurs spécifiques liées aux utilisateurs."""

    @classmethod
    def missing_cv(cls, resume_path: str):
        """
        Erreur levée quand un utilisateur n'a pas de CV.
        """
        return cls("Le CV {} n'est pas présent dans le dossier resume. Veuillez l'ajouter pour continuer".format(resume_path))

    @classmethod
    def duplicate_cv(cls, resume_path: str):
        """
        Erreur levée quand un CV avec le même nom existe déjà.
        """
        return cls("Un CV nommé {} existe déjà. Veuillez choisir un autre nom.".format(resume_path))


