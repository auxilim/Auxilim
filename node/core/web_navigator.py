import asyncio
import json
import os
import re
import time
from asyncio import timeout
from typing import Optional, Any, Coroutine, List
from browser_use import Browser
from browser_use.actor import Element
from browser_use.dom.serializer.serializer import DOMTreeSerializer
from browser_use.llm.openai.chat import ChatOpenAI
from bs4 import BeautifulSoup
from langchain.schema import SystemMessage

from node.ia.ai_model_management import AiModelManagement
from node.ia.ai_web_analyzer import AIWebAnalyzer
from node.tools.tools import split_selector_attribute

from pydantic import BaseModel
from typing import List, Optional

class Question(BaseModel):
    text: str
    type: str
    options: Optional[List[str]] = None  # pour radio/checkbox/select

class PageQuestions(BaseModel):
    questions: List[Question]

class WebNavigator:
    def __init__(self, user_data_dir, headless, logger, json_registry, ia_web_analyzer):
        """
        :param user_data_dir: dossier pour stocker les données utilisateur
        :param headless: mode sans affichage
        :param logger: instance du logger
        :param json_registry: registre JSON de l'application
        :param llm: modèle LLM optionnel pour l'identification IA
        """
        self.model_manager = AiModelManagement(provider="openai")
        self.llm_model = self.model_manager.get_chat_model()
        self.user_data_dir = user_data_dir
        self.headless = headless
        self.logger = logger
        self.json_registry = json_registry
        self.ia_web_analyzer = ia_web_analyzer
        self.browser = None
        self.session = None
        self.page = None

    # ---------------------------------------
    # INITIALISATION
    # ---------------------------------------
    async def start(self):
        self.browser = Browser(user_data_dir=self.user_data_dir, headless=self.headless)
        await self.browser.start()
        self.page = await self.browser.new_page()
        self.logger.info("Browser started and page created successfully.")

    # ---------------------------------------
    # OUTILS
    # ---------------------------------------
    def handle_elements_error(self, element_registry: dict, error: str):
        if "strict mode violation" in error:
            pass
        else:
            print(error)
            self.json_registry.set_status_registry(element_registry.get("key"), "error")
            self.logger.error(f"The element '{element_registry.get("key")}' is not valid and will be set as error")

    async def select_by_text(self, element: Element, text: str):
        """
        Sélectionne une option d'un élément <select> en fonction de son texte visible.

        Args:
            element: instance d'Element (browser_use, Playwright, etc.)
            text (str): texte affiché de l'option à sélectionner.

        Returns:
            str: valeur ('value') de l'option sélectionnée ou '' si non trouvée.
        """
        # Récupère l'objectId du <select> pour CDP
        object_id = await element._get_remote_object_id()
        if not object_id:
            raise RuntimeError("Impossible de récupérer le remote objectId du <select>")

        # JavaScript : cherche l'option par texte visible, la sélectionne et déclenche l'événement change
        js_code = f"""
        function() {{
            const select = this;
            const searchText = {repr(text.strip())}.toLowerCase();
            let found = false;

            for (const option of select.options) {{
                if (option.textContent.trim().toLowerCase() === searchText) {{
                    option.selected = true;
                    found = true;
                    break;
                }}
            }}

            if (found) {{
                select.dispatchEvent(new Event('input', {{ bubbles: true }}));
                select.dispatchEvent(new Event('change', {{ bubbles: true }}));
                return select.value;
            }} else {{
                return '';
            }}
        }}
        """

        result = await element._client.send.Runtime.callFunctionOn(
            params={
                "functionDeclaration": js_code,
                "objectId": object_id,
                "returnByValue": True,
            },
            session_id=element._session_id,
        )

        value = result.get("result", {}).get("value", "")
        return value

    async def _get_css_selector_from_element(self, element: Element) -> str | None:
        """
        Essaie de déduire un sélecteur CSS pour un élément browser_use.
        """
        try:
            # S’assurer que le DOM est bien disponible
            await element._client.send.DOM.getDocument(params={"depth": 0}, session_id=element._session_id)

            # Récupère le nodeId
            node_id = await element._get_node_id()
            if not node_id:
                return None

            # Décrit le nœud pour obtenir ses attributs
            node_info = await element._client.send.DOM.describeNode(
                params={"nodeId": node_id, "depth": 0},
                session_id=element._session_id,
            )
            node = node_info.get("node", {})
            node_name = node.get("nodeName", "").lower()
            attrs = node.get("attributes", [])

            # Transforme la liste plate ["id", "foo", "class", "bar"] en dict
            attr_dict = {attrs[i]: attrs[i + 1] for i in range(0, len(attrs), 2)} if attrs else {}

            # Génère un sélecteur simple et robuste
            if "id" in attr_dict:
                return f"{node_name}#{attr_dict['id']}"
            elif "class" in attr_dict:
                # Filtrer les classes qui commencent par 'mt' suivi d'un chiffre
                all_classes = attr_dict["class"].split()

                # Détecte les classes dynamiques du type mt1, mt2, ...
                has_mt_class = any(c.startswith("mt") and c[2:].isdigit() for c in all_classes)

                # Supprime les classes mt*
                filtered_classes = [c for c in all_classes if not (c.startswith("mt") and c[2:].isdigit())]

                selector = node_name
                if filtered_classes:
                    selector += "." + ".".join(filtered_classes)

                # Ajoute un sélecteur générique si une classe mt* a été détectée
                if has_mt_class:
                    selector += '[class*="mt"]'

                return selector
            elif "name" in attr_dict:
                return f"{node_name}[name='{attr_dict['name']}']"
            elif "data-testid" in attr_dict:
                return f"{node_name}[data-testid='{attr_dict['data-testid']}']"
            else:
                return node_name

        except Exception as e:
            self.logger.warning(f"Impossible de générer un sélecteur CSS : {e}")
            return None

    async def wait_for_selector_js(self, selector: str, timeout: float = 5.0):
        """Attend qu'un sélecteur soit présent dans le DOM (sans spammer les logs)."""
        script = """
            (selector, timeout) => new Promise((resolve, reject) => {
                const t0 = performance.now();
                const timer = setInterval(() => {
                    if (document.querySelector(selector)) {
                        clearInterval(timer);
                        resolve(true);
                    } else if (performance.now() - t0 > timeout * 1000) {
                        clearInterval(timer);
                        reject(`Timeout après ${timeout}s pour sélecteur ${selector}`);
                    }
                }, 100);
            });
        """
        try:
            # Certains wrappers ne loguent pas si tu passes la fonction compilée via evaluate_handle
            await self.evaluate(script, selector, timeout)
        except Exception:
            pass

    async def get_outer_html_from_element(self, element: Element) -> str:
        """
        Renvoie l'outerHTML de l'élément passé en paramètre.
        :param element: instance de la classe Element (avec _client, _session_id, _backend_node_id, _get_node_id)
        :return: str (le outerHTML ou '' en cas d'échec)
        """
        try:
            client = element._client
            session_id = element._session_id
            backend_node_id = getattr(element, "_backend_node_id", None)

            # Étape 1 : s'assurer que le document est demandé (évite 'Document needs to be requested first')
            try:
                await client.send.DOM.getDocument(session_id=session_id)
            except Exception:
                pass

            # Étape 2 : tentative via DOM.getOuterHTML (plus rapide)
            if backend_node_id is not None:
                try:
                    result = await client.send.DOM.getOuterHTML(
                        params={'backendNodeId': backend_node_id},
                        session_id=session_id,
                    )
                    outer = result.get('outerHTML') or result.get('result', {}).get('value')
                    if outer:
                        return outer
                except Exception:
                    pass

            # Étape 3 : fallback via Runtime.callFunctionOn (plus fiable)
            try:
                node_id = await element._get_node_id()
                resolve = await client.send.DOM.resolveNode(
                    params={'nodeId': node_id},
                    session_id=session_id,
                )
                object_id = resolve.get('object', {}).get('objectId')
                if object_id:
                    res = await client.send.Runtime.callFunctionOn(
                        params={
                            'functionDeclaration': 'function() { return this.outerHTML; }',
                            'objectId': object_id,
                            'returnByValue': True,
                        },
                        session_id=session_id,
                    )
                    return res.get('result', {}).get('value', '') or ''
            except Exception:
                pass

            return ''
        except Exception:
            return ''

    async def determine_element_from_list_with_ia(self, elements: list[Element], element_registry: dict) -> Element:
        # This method will determine which element is the most probable from a list
        html_content_element = [await self.get_outer_html_from_element(element) for element in elements]
        index = self.ia_web_analyzer.parse_element(str(html_content_element), element_registry.get("description"))
        self.logger.debug("According to the ia model, the right element is in index: " + str(index))
        self.json_registry.set_order_registry(element_registry.get("key"), index)
        return elements[int(index)]

    async def get_child_element_css_selector(self, element: Element, tag_name: str) -> str:
        html_element_global = await self.get_outer_html_from_element(element)
        soup = BeautifulSoup(html_element_global, "html.parser")

        # Cherche un input
        html_element = soup.find(tag_name)
        if html_element is None:
            return ""
        tag = html_element.name or "*"

        # 1️⃣ ID → le plus spécifique
        el_id = html_element.get("id")
        if el_id:
            return f"{tag}#{el_id}"

        # 2️⃣ Classes
        classes = html_element.get("class", [])
        # Supprime les classes dynamiques (ex: mt1, mt23, randomhash123)
        filtered_classes = [
            c for c in classes
            if not re.match(r"mt\d+$", c) and len(c) < 30  # filtrage de classes volatiles ou trop longues
        ]
        class_selector = ".".join(filtered_classes)
        selector = f"{tag}.{class_selector}" if class_selector else tag

        # 3️⃣ Attributs utiles
        for attr in ["name", "data-testid", "data-test", "aria-label", "type", "placeholder"]:
            val = html_element.get(attr)
            if val:
                safe_val = val.strip().replace('"', '\\"')
                selector += f'[{attr}="{safe_val}"]'
                break  # un seul attribut suffit souvent

        # 4️⃣ Fallback pour les attributs "data-*" personnalisés
        if not any(k in selector for k in ["[data-", "[aria-", "[name="]):
            for attr, val in html_element.attrs.items():
                if attr.startswith("data-"):
                    safe_val = str(val).strip().replace('"', '\\"')
                    selector += f'[{attr}="{safe_val}"]'
                    break

        # 5️⃣ Si aucune info unique, ajoute le texte ou placeholder
        text = html_element.get_text(strip=True)
        if not any(sym in selector for sym in ["#", ".", "["]) and text:
            selector += f':has-text("{text[:20]}")'

        return selector

    async def separate_question_from_answer_field(self, element: Element, job_board: str, question_type: str):
        # This method will take the element and separate the question to the answer field
        if question_type == "text":
            text_question_element = self.json_registry.get_element(job_board, "apply", "text_question")
            text = text_question_element.get("element").get("text")
            answer_field = text_question_element.get("element").get("answer_field")
            text_question_selector = await self.get_child_element_css_selector(element, text)
            answer_field_question_selector = await self.get_child_element_css_selector(text_question_element, answer_field)
            text_elements = await self.page.get_elements_by_css_selector(text_question_selector)
            answer_elements = await self.page.get_elements_by_css_selector(answer_field_question_selector)
            return {text_elements[0], answer_elements[0]}
        elif question_type == "button":
            text_question_element = self.json_registry.get_element(job_board, "apply", "button_question")
            text = text_question_element.get("element").get("text")
            answer_field = text_question_element.get("element").get("answer_field")
            text_question_selector = await self.get_child_element_css_selector(text_question_element, text)
            answer_field_question_selector = await self.get_child_element_css_selector(text_question_element,answer_field)
            text_elements = await self.page.get_elements_by_css_selector(text_question_selector)
            answer_elements = await self.page.get_elements_by_css_selector(answer_field_question_selector)
        elif question_type == "select":
            text_question_element = self.json_registry.get_element(job_board, "apply", "select_question")
            text = text_question_element.get("element").get("text")
            answer_field = text_question_element.get("element").get("answer_field")
            text_question_selector = await self.get_child_element_css_selector(element, text)
            answer_field_question_selector = await self.get_child_element_css_selector(element, answer_field)
            text_elements = await self.page.get_elements_by_css_selector(text_question_selector)
            answer_elements = await self.page.get_elements_by_css_selector(answer_field_question_selector)
            return text_elements[0], answer_elements[0]

    async def get_question_type_from_element(self, element: Element) -> Optional[str]:
        try:
            """
               Détermine le type de question d'un élément HTML.
               html_element : str (HTML complet du container de la question)
               Retourne : 'text', 'radio', 'checkbox', 'select' ou None si impossible
               """
            html_element = await self.get_outer_html_from_element(element)
            soup = BeautifulSoup(html_element, "html.parser")

            # Cherche un input
            input_tag = soup.find("input")
            if input_tag:
                input_type = input_tag.get("type", "text").lower()
                if input_type == "text":
                    return "text"
                elif input_type == "radio":
                    return "button"
                elif input_type == "checkbox":
                    return "checkbox"
                else:
                    return input_type  # peut-être number, email, etc.

            # Cherche un select
            if soup.find("select"):
                return "select"

            # Cherche un bouton (rare dans les questions)
            if soup.find("button"):
                return "button"

            return "unknown"
        except Exception as e:
            self.logger.warning(f"Impossible de récupérer le tag name : {e}")
            return None

    async def evaluate_on_element(self, element, page_function: str, *args):
        """
        Exécute une fonction JavaScript sur un élément DOM spécifique.

        Args:
            element: L'élément (doit avoir un _client, un _session_id et un _get_node_id())
            page_function (str): Fonction JS du type (el, ...) => {...}
            *args: Arguments à passer à la fonction JS

        Returns:
            La valeur retournée par la fonction JS (convertie en Python)
        """
        # Vérifie la validité du code JS
        if not (page_function.startswith('(') and '=>' in page_function):
            raise ValueError(f"Invalid JS function format: {page_function[:60]}...")

        # 1️⃣ Récupère le nodeId de l’élément
        node_id = await element._get_node_id()

        # 2️⃣ Résout le nodeId → objectId (nécessaire pour exécuter du JS dessus)
        resolve = await element._client.send.DOM.resolveNode(
            {"nodeId": node_id},
            session_id=element._session_id
        )
        object_id = resolve["object"].get("objectId")
        if not object_id:
            raise RuntimeError("Impossible de résoudre le nodeId en objectId")

        # 3️⃣ Prépare la fonction JS à exécuter
        js_function = f"function(...args) {{ return ({page_function})(this, ...args); }}"

        # 4️⃣ Appelle la fonction via le protocole DevTools
        result = await element._client.send.Runtime.callFunctionOn(
            {
                "functionDeclaration": js_function,
                "objectId": object_id,
                "arguments": [{"value": arg} for arg in args],
                "returnByValue": True,
                "awaitPromise": True,
            },
            session_id=element._session_id
        )

        # 5️⃣ Gestion des erreurs
        if "exceptionDetails" in result:
            err = result["exceptionDetails"]
            msg = err.get("text", "Erreur JavaScript inconnue")
            raise RuntimeError(f"Erreur JS: {msg}")

        # 6️⃣ Retourne la valeur résultante
        value = result.get("result", {}).get("value")
        if isinstance(value, (dict, list)):
            return json.dumps(value)
        return value

    async def evaluate(self, page_function: str, *args) -> str:
        """
        Version silencieuse de self.page.evaluate().
        Exécute du JavaScript sans afficher de logs dans la console.
        """

        # On réutilise la logique de construction d'expression
        session_id = await self.page._ensure_session()

        # Copie du _fix_javascript_string (si disponible)
        fix_js = getattr(self.page, "_fix_javascript_string", lambda x: x)
        page_function = fix_js(page_function)

        if not (page_function.startswith('(') and '=>' in page_function):
            raise ValueError(f"JavaScript code must start with (...args) => format. Got: {page_function[:50]}...")

        if args:
            import json
            arg_strs = [json.dumps(arg) for arg in args]
            expression = f"({page_function})({', '.join(arg_strs)})"
        else:
            expression = f"({page_function})()"

        # Exécute le code sans print
        params = {
            "expression": expression,
            "returnByValue": True,
            "awaitPromise": True
        }

        result = await self.page._client.send.Runtime.evaluate(params, session_id=session_id)

        if 'exceptionDetails' in result:
            raise RuntimeError(f'JavaScript evaluation failed: {result["exceptionDetails"]}')

        value = result.get('result', {}).get('value')

        # Même logique de conversion que dans evaluate()
        if value is None:
            return ''
        elif isinstance(value, str):
            return value
        else:
            import json
            try:
                return json.dumps(value) if isinstance(value, (dict, list)) else str(value)
            except (TypeError, ValueError):
                return str(value)

    async def wait_for_page_load(self, timeout: float = 5.0):
        """
        Attend que la page soit stable (aucune modification DOM pendant un certain temps).
        """
        start_time = time.time()

        while True:
            ready_state = await self.evaluate("() => document.readyState")
            if ready_state == "complete":
                break
            if time.time() - start_time > timeout:
                break
            await asyncio.sleep(0.2)

    async def get_answer_proposition_from_element(self, element: Element, element_type: str) -> str:
        if element_type == "button":
            return await self.evaluate_on_element(element, "(el) => Array.from(el.querySelectorAll('input')).map(i => i.value)")
        elif element_type == "select":
            # Get the text of the select element
            html_element = await self.get_outer_html_from_element(element)
            soup = BeautifulSoup(html_element, "html.parser")
            options = soup.find_all("option")

            # Extrait le texte de chaque option, en ignorant "Sélectionnez une option"
            filtered_texts = []
            for opt in options:
                text = opt.get_text().strip()  # supprime espaces avant/après seulement
                if text.lower() != "sélectionnez une option":
                    filtered_texts.append(text)

            # Assemble avec un point-virgule
            return "; ".join(filtered_texts)

        else:
            return ""

    async def get_element(self, element_registry: dict) -> Element | None:
        """Essaye de récupérer un élément via CSS, sinon via IA."""
        try:
            await self.wait_for_selector_js(element_registry.get("element"))
            elements = await self.page.get_elements_by_css_selector(element_registry.get("element"))
            if len(elements) == 1:
                self.logger.debug("Success to find the element {} by css_selector".format(element_registry.get("key")))
                return elements[0]
            elif len(elements) > 1:
                # In this case, either the order is already present and will be used, or an IA will try to find it
                if element_registry.get("order") != "0":
                    return elements[int(element_registry.get("order")) - 1]
                else:
                    return await self.determine_element_from_list_with_ia(elements, element_registry)
        except Exception as e:
            self.logger.debug("The selector {} is not available, trying to use the ia".format(element_registry.get("element")))

        try:
            element = await self.page.get_element_by_prompt(element_registry.get("description"), llm=self.llm_model)
            selector = await self._get_css_selector_from_element(element)
            self.json_registry.set_element_registry_from_step(element_registry.get("key"), selector)
            self.logger.debug("A new selector has been created: {}".format(selector))
            return element
        except Exception as error:
            self.handle_elements_error(element_registry, str(error))
            return None

    async def get_elements(self, element_registry: dict) -> List[Element] | None:
        """Essaye de récupérer un élément via CSS, sinon via IA."""
        try:
            await self.wait_for_selector_js(element_registry.get("element"))
            elements = await self.page.get_elements_by_css_selector(element_registry.get("element"))
            if len(elements) > 0:
                self.logger.debug("Success to find the element list {} by css_selector".format(element_registry.get("key")))
                return elements
            else:
                self.logger.debug("The selector {} is not available, trying to use the ia".format(element_registry.get("element")))
        except Exception as e:
            self.logger.debug("The selector {} is not available, trying to use the ia".format(element_registry.get("element")))

        try:
            element = await self.page.get_element_by_prompt(element_registry.get("description"), llm=self.llm_model)
            if element:
                selector = await self._get_css_selector_from_element(element)
                self.json_registry.set_element_registry_from_step(element_registry.get("key"), selector)
                self.logger.debug("A new selector has been created: {}".format(selector))
                return await self.page.get_elements_by_css_selector(element_registry.get("element"))
            else:
                self.logger.error("Unable to find the element {} with get_element_by_prompt".format(element_registry.get("key")))
                return []
        except Exception as error:
            self.handle_elements_error(element_registry, str(error))
            return []

    # ---------------------------------------
    # NAVIGATION
    # ---------------------------------------
    async def go_to(self, url: str):
        """Navigue vers une URL si ce n’est pas déjà la page actuelle."""
        if await self.page.get_url() != url:
            await self.page.goto(url)
            await self.wait_for_page_load(4000)
            self.logger.debug("Redirecting to the url {}".format(await self.page.get_url()))
            await asyncio.sleep(2)

    # ---------------------------------------
    # INTERACTIONS
    # ---------------------------------------
    async def click(self, element_registry: dict) -> bool:
        """Clique sur un élément."""
        try:
            browser_use_element = await self.get_element(element_registry)
            if browser_use_element:
                await browser_use_element.click()
                self.logger.debug("The element {} has been clicked".format(element_registry.get("key")))
                await self.wait_for_page_load(4000)
                return True
            else:
                self.logger.error(f"Impossible de cliquer : {element_registry.get('element')} non trouvé.")
                return False
        except Exception as e:
            self.handle_elements_error(element_registry, str(e))
            return False

    async def get_text(self, element_registry: dict = None, element: Element = None) -> str:
        """
        Récupère le texte d’un élément, compatible Playwright et browser_use.
        """
        try:
            # 1️⃣ Trouver le premier élément correspondant (via CSS ou IA)
            if not element and element_registry:
                element = await self.get_element(element_registry)
                if not element:
                    self.logger.debug("Element {} not found.".format(element_registry.get("element")))
                    return ""

            # 2️⃣ Récupère l'identifiant distant de l'élément
            object_id = await element._get_remote_object_id()
            if not object_id:
                raise Exception("Aucun objectId trouvé pour l’élément CDP")

            # 3️⃣ Exécute du JS sur l’élément pour récupérer son texte
            result = await element._client.send.Runtime.callFunctionOn(
                params={
                    "functionDeclaration": """
                        function() {
                            function isVisuallyHidden(el) {
                                if (!el) return false;
                                const cls = el.className || '';
                                const style = window.getComputedStyle(el);
                                return (
                                    cls.toString().includes('visually-hidden') ||
                                    style.display === 'none' ||
                                    style.visibility === 'hidden' ||
                                    style.opacity === '0'
                                );
                            }

                            function getVisibleText(el) {
                                let text = '';
                                for (const node of el.childNodes) {
                                    if (node.nodeType === Node.TEXT_NODE) {
                                        text += node.textContent.trim() + ' ';
                                    } else if (node.nodeType === Node.ELEMENT_NODE) {
                                        // Garder l'élément s'il n'est pas visuellement caché
                                        if (!isVisuallyHidden(node)) {
                                            text += getVisibleText(node);
                                        }
                                    }
                                }
                                return text.trim();
                            }

                            return getVisibleText(this);
                        }
                        """,
                    "objectId": object_id,
                    "returnByValue": True,
                },
                session_id=element._session_id,
            )

            return result.get("result", {}).get("value", "") or ""

        except Exception as e:
            self.handle_elements_error(element_registry, str(e))
            return ""

    async def fill_text(self, value: str, element_registry: dict = None, element: Element = None):
        """Remplit un champ texte."""
        try:
            if not element and element_registry:
                element = await self.get_element(element_registry)
            if element:
                await element.fill(value)
                self.logger.debug("Success to fill the text field.")
            else:
                self.logger.error(f"Unable to fill the text field. The element has not been found.")
        except Exception as e:
            self.handle_elements_error(element_registry, str(e))

    async def fill_button(self, value: str, element_registry: dict = None, element: Element = None):
        """Fill a number input, optionally scoped to a parent selector"""
        try:
            if not element and element_registry:
                element = await self.get_element(element_registry)
            if element:
                await element.fill(value)
                self.logger.debug("Success to fill the button.")
            else:
                self.logger.error(f"Unable to fill the button. The element has not been found.")
        except Exception as e:
            self.handle_elements_error(element_registry, str(e))

    async def fill_checkbox(self, element_registry: dict, value: bool):
        """Coche ou décoche une case."""
        try:
            element = await self.get_element(element_registry)
            if element:
                print(self.get_outer_html_from_element(element))
                await element.check()
            else:
                self.logger.error(f"Unable to find the checkbox element.")

        except Exception as e:
            self.handle_elements_error(element_registry, str(e))

    async def fill_number(self, element_registry: dict, value: int):
        """Remplit un champ numérique."""
        try:
            elem = await self.get_element(element_registry)
            if elem:
                await elem.fill(str(value))
        except Exception as e:
            self.handle_elements_error(element_registry, str(e))

    async def fill_date(self, element_registry: dict, date_str: str):
        """Remplit un champ date."""
        try:
            elem = await self.get_element(element_registry)
            if elem:
                await elem.fill(date_str)
        except Exception as e:
            self.handle_elements_error(element_registry, str(e))

    async def fill_select(self, value: str, element_registry: dict = None, element: Element = None) -> bool:
        """Sélectionne une option dans un <select> selon le texte visible."""
        try:
            if not element and element_registry:
                element = await self.get_element(element_registry)

            if not element:
                self.logger.error(f"Impossible de trouver le select : {element_registry.get("element")}")
                return False

            await self.select_by_text(element, value)
            return True

        except Exception as e:
            self.logger.error("Error on fill_select")
            self.handle_elements_error(element_registry.get("element"), str(e))

    async def upload_file(self, selector: str, file_path: str):
        """Upload un fichier."""
        try:
            elem = await self.get_element(selector, description="champ de fichier")
            if elem:
                await elem.set_input_files(file_path)
        except Exception as e:
            self.handle_elements_error(selector, str(e))

    # ---------------------------------------
    # FERMETURE
    # ---------------------------------------
    async def close(self):
        """Ferme le navigateur."""
        if self.browser:
            await self.browser.close()
