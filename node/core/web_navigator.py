import asyncio
import json
import os
import re
import time
from browser_use import Browser
from browser_use.actor import Element
from bs4 import BeautifulSoup, Tag
from pydantic import BaseModel
from typing import List, Optional, Any, Coroutine

from node.core.auxilim_api import AuxilimApi
from node.core.errors import AuxilimErrorManagement, ElementNotFoundError
from node.ia.ai_model_management import AiModelManagement
from node.ia.browser_use_wrapper import BrowserUseWrapper
from node.tools.json_registry import JsonRegistry
from node.tools.tools import minify_html, extract_job_id, str_to_dict


class Question(BaseModel):
    text: str
    type: str
    options: Optional[List[str]] = None  # pour radio/checkbox/select

class PageQuestions(BaseModel):
    questions: List[Question]

class JobOffer(BaseModel):
    title: str
    location: str
    href: str

class JobOfferList(BaseModel):
    job_offer: List[JobOffer]

class WebNavigator:
    def __init__(self, user_data_dir, logger, ia_web_analyzer):
        """
        :param user_data_dir: folder for cookies storage
        :param logger: instance of the logger
        :param ia_web_analyzer: instance of the ia web analyzer, to analyze the html content
        """
        self.user_data_dir = user_data_dir
        self.logger = logger
        self.json_registry = JsonRegistry()
        self.model_manager = AiModelManagement(self.logger)
        self.auxilim_error_management = AuxilimErrorManagement()
        self.auxilim_api = AuxilimApi(self.logger)
        self.llm_model = self.model_manager.browser_use_model
        self.browser_use_wrapper = BrowserUseWrapper(self.logger, self.user_data_dir)
        self.ia_web_analyzer = ia_web_analyzer
        self.browser = None
        self.session = None
        self.page = None

        AuxilimErrorManagement.set_logger(self.logger)
        AuxilimErrorManagement.set_auxilim_api(self.auxilim_api)

    # ---------------------------------------
    # INITIALISATION
    # ---------------------------------------
    async def start(self):
        # Start an instance of browser use browser
        self.browser = Browser(user_data_dir=self.user_data_dir, headless=self.json_registry.get_node_config('headless'))
        await self.browser.start()
        self.page = await self.browser.get_current_page()
        self.logger.info("Browser started and page created successfully.")

    # ---------------------------------------
    # TOOLS
    # ---------------------------------------
    @staticmethod
    async def select_by_text(element: Element, text: str) -> str:
        """Select an option from a select element by text"""
        # Get the select object_id for the CDP
        object_id = await element._get_remote_object_id()
        if not object_id:
            raise RuntimeError("Impossible de récupérer le remote objectId du <select>")

        # Use javascript to find and select the right element with visible text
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

    @staticmethod
    def is_dynamic_class(class_name: str) -> bool:
        """Heuristic to detect likely dynamic or hashed CSS classes."""
        if len(class_name) < 8:
            return False
        if re.search(r"[-_]", class_name):
            return False
        if re.search(r"(form|button|input|dash|menu|nav|header|footer|item|card|container|wrapper|content)", class_name,
                     re.I):
            return False
        if re.match(r"^[A-Za-z0-9]+$", class_name) and len(class_name) > 20:
            return True
        ratio = sum(1 for c in class_name if c.isupper()) / len(class_name)
        if 0.3 < ratio < 0.7 and len(class_name) > 15:
            return True
        return False

    @staticmethod
    async def is_button_checked(element: Element) -> bool:
        """
        Vérifie si un bouton est déjà sélectionné, en se basant sur l'attribut aria-label="Sélectionné".
        Retourne True si sélectionné, sinon False.
        """
        try:
            object_id = await element._get_remote_object_id()
            if not object_id:
                raise RuntimeError("Impossible de récupérer l'objectId de l'élément")

            result = await element._client.send.Runtime.callFunctionOn(
                params={
                    "functionDeclaration": """
                        function() {
                            const label = this.getAttribute('aria-label') || '';
                            return label.toLowerCase().includes('sélectionné');
                        }
                    """,
                    "objectId": object_id,
                    "returnByValue": True,
                },
                session_id=element._session_id,
            )

            return bool(result.get("result", {}).get("value", False))
        except Exception:
            return False

    async def _safe_cdp_call(self, func, *args, **kwargs):
        try:
            return await func(*args, **kwargs)
        except Exception as e:
            self.logger.error("CDP call failed: %s", e)
            return None

    async def upload_files_via_cdp(self, element: Element, files: list):
        """
        Upload files into an <input type="file"> using browser_use CDP client.
        """
        if isinstance(files, str):
            files = [files]

        # Safety checks
        if not hasattr(element, "_client") or not hasattr(element, "_session_id"):
            raise ValueError("Invalid browser-use Element: missing _client or _session_id")

        # Get nodeId
        try:
            node_id = await element._get_node_id()
        except Exception as e:
            raise RuntimeError(f"Unable to retrieve nodeId: {e}")

        if not node_id:
            raise RuntimeError("CDP returned an empty nodeId")

        # Correct CDP call for browser-use's CDPLibrary
        try:
            await element._client.send.DOM.setFileInputFiles(
                params={
                    "nodeId": node_id,
                    "files": files,
                },
                session_id=element._session_id,
            )
        except Exception as e:
            raise RuntimeError(f"CDP failed during DOM.setFileInputFiles: {e}")

    async def click_js(self, element):
        """
        Force un clic JavaScript sur un élément browser_use.
        Fonctionne même si l'élément est recouvert ou non interactif.
        """

        script = """
        (el) => {
            // Création d'un événement 'click' très proche d'un clic humain
            const event = new MouseEvent('click', {
                view: window,
                bubbles: true,
                cancelable: true,
                composed: true
            });
            el.dispatchEvent(event);
            return true;
        }
        """

        return await self.evaluate_on_element(element, script)

    async def is_element_covered(self, element:Element) -> str:
        """
        Vérifie si un élément est recouvert par un autre élément.
        Utilise browser.evaluate() de browser_use.
        Retourne :
            {
                "is_covered": bool,
                "covering": str | None
            }
        """

        script = """
        (el) => {
            const rect = el.getBoundingClientRect();
            const x = rect.left + rect.width / 2;
            const y = rect.top + rect.height / 2;

            // Élément réellement sous le curseur
            const topEl = document.elementFromPoint(x, y);

            if (topEl === el || el.contains(topEl)) {
                return { is_covered: false, covering: null };
            }

            let desc = topEl.tagName;
            if (topEl.id) desc += "#" + topEl.id;
            if (topEl.className) desc += "." + topEl.className.toString().replaceAll(" ", ".");

            return { is_covered: true, covering: desc };
        }
        """

        return await self.evaluate_on_element(element, script)

    async def get_css_selector_from_element(self, element: "Element | Tag | str") -> str | None:
        """
        Generate a robust CSS selector from either a browser_use Element or an HTML tag.
        Now protected against CDP timeouts and unstable DOM calls.
        """
        try:
            # -------------------------------------------------------
            # CASE 1️⃣ BeautifulSoup Tag OR raw HTML
            # -------------------------------------------------------
            if isinstance(element, Tag) or isinstance(element, str):
                if isinstance(element, str):
                    soup = BeautifulSoup(element, "html.parser")
                    element = soup.find()
                    if not element:
                        return None

                node_name = element.name.lower()
                attr_dict = element.attrs or {}

            # -------------------------------------------------------
            # CASE 2️⃣ browser_use.Element → CDP requests (danger zone)
            # -------------------------------------------------------
            else:
                # Pré-check : si l'élément n'a pas exactement les bonnes propriétés, on évite un crash
                if not hasattr(element, "_client") or not hasattr(element, "_session_id"):
                    self.logger.warning("Invalid element: missing CDP client/session")
                    return None

                # Obtenir le nodeId (protégé)
                try:
                    node_id = await self._safe_cdp_call(
                        element._get_node_id
                    )
                except Exception as e:
                    self.logger.error("Exception when calling CDP client/session: %s", e)
                    return None

                if not node_id:
                    self.logger.warning("There is no node id")
                    return None

                # Récupérer les infos du nœud
                try:
                    node_info = await self._safe_cdp_call(
                        element._client.send.DOM.describeNode,
                        params={"nodeId": node_id, "depth": 0},
                        session_id=element._session_id
                    )
                except Exception as e:
                    self.logger.error("Exception when calling CDP client/session with DOM: %s", e)
                    return None

                node = node_info.get("node", {})
                node_name = node.get("nodeName", "").lower()

                attrs = node.get("attributes", [])
                attr_dict = {attrs[i]: attrs[i + 1] for i in range(0, len(attrs), 2)} if attrs else {}

            # -------------------------------------------------------
            # CSS GENERATION
            # -------------------------------------------------------

            # 1️⃣ id
            if "id" in attr_dict:
                raw_id = str(attr_dict["id"])
                if re.match(r"^[A-Za-z_-][A-Za-z0-9_-]*$", raw_id):
                    return f"{node_name}#{raw_id}"
                safe_id = raw_id.replace('"', '\\"')
                return f'{node_name}[id="{safe_id}"]'

            # 2️⃣ classes
            if "class" in attr_dict:
                all_classes = attr_dict["class"]
                if isinstance(all_classes, str):
                    all_classes = all_classes.split()

                has_mt_class = any(c.startswith("mt") and c[2:].isdigit() for c in all_classes)

                filtered_classes = [
                    c for c in all_classes
                    if not (c.startswith("mt") and c[2:].isdigit())
                       and not self.is_dynamic_class(c)
                ]

                selector = node_name

                if filtered_classes:
                    selector += "." + ".".join(filtered_classes)

                if has_mt_class:
                    selector += '[class*="mt"]'

                if not filtered_classes:
                    stable_fragments = [c for c in all_classes if re.search(r"[a-z]{3,}", c)]
                    if stable_fragments:
                        selector = f'{node_name}[class*="{stable_fragments[0]}"]'
                    else:
                        selector = node_name

                return selector

            # 3️⃣ fallbacks
            if "name" in attr_dict:
                return f"{node_name}[name='{attr_dict['name']}']"

            if "data-testid" in attr_dict:
                return f"{node_name}[data-testid='{attr_dict['data-testid']}']"

            if "aria-label" in attr_dict:
                return f"{node_name}[aria-label='{attr_dict['aria-label']}']"

            # 4️⃣ ultimate fallback: tag name
            return node_name

        except Exception as e:
            self.logger.warning("Unable to generate CSS selector: %s", e)
            return None

    async def check_css_selector_validity(self, css_selector: str) -> bool:
        # This method will check if the selector given as parameter is valid to get a browser element from it
        try:
            element = await self.page.get_elements_by_css_selector(css_selector)
            if element:
                return True
            else:
                return False
        except Exception as e:
            return False

    async def wait_for_selector_js(self, selector: str, timeout: float = 5.0):
        """Wait for a JavaScript selector to appear in the DOM"""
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
            await self.evaluate(script, selector, timeout)
        except Exception:
            pass

    async def get_main_element_html(self, element_registry: dict) -> str:
        main_element = await self.page.get_elements_by_css_selector(element_registry.get("main_element"))
        if len(main_element) != 1:
            raise ValueError("The ia web analyzer cannot find the main element of {}".format(element_registry.get("key")))
        return await self.get_outer_html_from_element(main_element[0])

    @staticmethod
    async def get_outer_html_from_element(element: Element) -> str:
        """Returns the outer html from a browser_use Element"""
        try:
            client = element._client
            session_id = element._session_id
            backend_node_id = getattr(element, "_backend_node_id", None)

            # Make sure the document is loaded
            try:
                await client.send.DOM.getDocument(session_id=session_id)
            except Exception:
                pass

            # Get fast answer from DOM.getOuterHTML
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

            # Get answer from Runtime.callFunctionOn (more reliable)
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
                else:
                    return ''
            except Exception:
                return ''

        except Exception:
            return ''

    async def determine_element_from_list_with_ia(self, elements: list[Element], element_registry: dict) -> Element | None:
        """This method will determine which element is the most probable from a list"""
        main_element_html = [await self.get_outer_html_from_element(element) for element in elements]
        index = await self.ia_web_analyzer.parse_element(main_element_html, element_registry.get("description"))
        if index.isdigit() and int(index) != 0:
            self.json_registry.set_order_registry(element_registry.get("key"), index)
            self.logger.debug("According to the ia model, the right element is in index: " + str(int(index)-1))
            return elements[int(index) -1]
        else:
            self.logger.debug("The ia model cannot determine the right int order element.")
            return None

    async def get_html(self) -> str | None:
        """
        Return the full HTML content of the current page (using browser_use).
        """
        try:
            # Assure-toi que la page est prête
            session_id = await self.page._ensure_session()

            # Évalue du JavaScript dans le contexte de la page
            result = await self.page._client.send.Runtime.evaluate(
                params={"expression": "document.documentElement.outerHTML"},
                session_id=session_id
            )

            html = result.get("result", {}).get("value", None)
            return html

        except Exception as e:
            self.logger.warning(f"Unable to retrieve HTML content: {e}")
            return None

    async def define_main_tag_element(self, element: Element) -> str:
        # Determine the main element of a browser_element
        html_content = await self.get_outer_html_from_element(element)
        soup = BeautifulSoup(html_content, "html.parser")
        tag = next((el for el in soup.find_all(True)), None)
        if not tag:
            return "other"

        return tag.name.lower()

    async def get_child_element_css_selector(self, element: Element, tag_name: str) -> str:
        """Get a web element from a tag element inside a browser_use Element"""
        html_element_global = await self.get_outer_html_from_element(element)
        soup = BeautifulSoup(html_element_global, "html.parser")

        # Find the tag name
        html_element = soup.find(tag_name)
        if html_element is None:
            self.logger.error(f"Unable to find element '{tag_name}' inside browser_use element")
            return ""
        tag = html_element.name or "*"

        # Get id if possible
        el_id = html_element.get("id")
        if el_id:
            return f"{tag}#{el_id}"

        # Get the classes, without the dynamic ones (mt...)
        classes = html_element.get("class") or []
        filtered_classes = [
            c for c in classes
            if not re.match(r"mt\d+$", c) and len(c) < 30  # filtrage de classes volatiles ou trop longues
        ]
        class_selector = ".".join(filtered_classes)
        selector = f"{tag}.{class_selector}" if class_selector else tag

        # Useful attributes
        for attr in ["name", "data-testid", "data-test", "aria-label", "type", "placeholder"]:
            val = html_element.get(attr)
            if val:
                safe_val = val.strip().replace('"', '\\"')
                selector += f'[{attr}="{safe_val}"]'
                break

        # Fallback for attributes "data-*"
        if not any(k in selector for k in ["[data-", "[aria-", "[name="]):
            for attr, val in html_element.attrs.items():
                if attr.startswith("data-"):
                    safe_val = str(val).strip().replace('"', '\\"')
                    selector += f'[{attr}="{safe_val}"]'
                    break

        # If no unique information has been found, adding the text or placeholder
        text = html_element.get_text(strip=True)
        if not any(sym in selector for sym in ["#", ".", "["]) and text:
            selector += f':has-text("{text[:20]}")'

        return selector

    async def separate_question_from_answer_field(self, element: Element, job_board: str, question_type: str, index: int) -> tuple[Any, Any]:
        """This method will take the element and separate the question to the answer field"""
        if question_type == "text":
            question_element = self.json_registry.get_element(job_board, "apply", "text_question")
        elif question_type == "button":
            question_element = self.json_registry.get_element(job_board, "apply", "button_question")
        elif question_type == "select":
            question_element = self.json_registry.get_element(job_board, "apply", "select_question")
        else:
            return None, None

        # Get the type of tag for text and answer field
        text = question_element.get("element").get("text")
        answer_field = question_element.get("element").get("answer_field")

        # Get the selector for the element
        text_question_selector = await self.get_child_element_css_selector(element, text)
        answer_field_question_selector = await self.get_child_element_css_selector(element, answer_field)

        # get the element
        text_elements = await self.page.get_elements_by_css_selector(text_question_selector)
        answer_elements = await self.page.get_elements_by_css_selector(answer_field_question_selector)

        # Since the selector can lead to multiple identical elements, using the index to know the right one
        if len(text_elements) == 1 and len(answer_elements) == 1:
            return  text_elements[0], answer_elements[0]
        elif len(text_elements) != 1 and len(answer_elements) == 1:
            return text_elements[index], answer_elements[0]
        else:
            return text_elements[index], answer_elements[index]

    async def get_question_type_from_element(self, element: Element) -> str:
        try:
            """
               Get the question type from a browser_use element
               The question can be: 'text', 'radio', 'checkbox', 'select' or 'unknown' if not found
               """
            html_element = await self.get_outer_html_from_element(element)
            soup = BeautifulSoup(html_element, "html.parser")

            # Find a potential input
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

            # Find a potential select
            if soup.find("select"):
                return "select"

            # Find a potential button
            if soup.find("button"):
                return "button"

            return "unknown"
        except Exception as e:
            self.logger.warning(f"An error occurred on get_question_type_from_element: {e}")
            return "unknown"

    @staticmethod
    async def evaluate_on_element(element, page_function: str, *args) -> str:
        """Execute javascript on a browser_use element"""

        # Get the element node id
        node_id = await element._get_node_id()

        # Resolve node id to get the object id, required to execute javascript
        resolve = await element._client.send.DOM.resolveNode(
            {"nodeId": node_id},
            session_id=element._session_id
        )
        object_id = resolve["object"].get("objectId")
        if not object_id:
            raise RuntimeError("Unable to resolve the node id to object id")

        # Get ready and execute the script via DevTools
        js_function = f"function(...args) {{ return ({page_function})(this, ...{json.dumps(args)}); }}"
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

        # Manage javascript execution errors
        if "exceptionDetails" in result:
            err = result["exceptionDetails"]
            msg = err.get("text", "Erreur JavaScript inconnue")
            raise RuntimeError(f"Erreur JS: {msg}")

        # Return the output
        value = result.get("result", {}).get("value")
        if isinstance(value, (dict, list)):
            return json.dumps(value)
        return value

    async def evaluate(self, page_function: str, *args) -> str|bool:
        """Execute javascript on a page (Reproduction of page.evaluate from browser_use but without print"""

        # Get session id
        session_id = await self.page._ensure_session()

        # Copy of _fix_javascript_string
        fix_js = getattr(self.page, "_fix_javascript_string", lambda x: x)
        page_function = fix_js(page_function)

        if args:
            import json
            arg_strs = [json.dumps(arg) for arg in args]
            expression = f"({page_function})({', '.join(arg_strs)})"
        else:
            expression = f"({page_function})()"

        # Javascript code evaluation
        params = {
            "expression": expression,
            "returnByValue": True,
            "awaitPromise": True
        }
        result = await self.page._client.send.Runtime.evaluate(params, session_id=session_id)

        # Manage js errors
        if 'exceptionDetails' in result:
            raise RuntimeError(f'JavaScript evaluation failed: {result["exceptionDetails"]}')

        value = result.get('result', {}).get('value')

        # Format results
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
        """Wait for page to load"""
        start_time = time.time()

        while True:
            ready_state = await self.evaluate("() => document.readyState")
            if ready_state == "complete":
                break
            if time.time() - start_time > timeout:
                break
            await asyncio.sleep(0.2)

    # ---------------------------------------
    # BROWSER USE TOOLS
    # ---------------------------------------
    async def get_answer_proposition_from_element(self, element: Element, element_type: str) -> str:
        """Extract the answer proposition from a browser_use element for some question type"""
        if element_type == "button":
            return await self.evaluate_on_element(element, "(el) => Array.from(el.querySelectorAll('input')).map(i => i.value)")
        elif element_type == "select":
            # Get the text of the select element
            html_element = await self.get_outer_html_from_element(element)
            soup = BeautifulSoup(html_element, "html.parser")
            options = soup.find_all("option")

            # Extract options text, without some expressions "Sélectionnez une option"
            banned_expressions = ["sélectionnez une option"]
            filtered_texts = []
            for opt in options:
                text = opt.get_text().strip()  # supprime espaces avant/après seulement
                if text.lower() not in banned_expressions :
                    filtered_texts.append(text)

            # Join results with semicolons
            return ";".join(filtered_texts)

        else:
            return "none"

    @AuxilimErrorManagement.safe_ai_action("get_element_probability")
    async def get_element_probability(self, element_registry: dict, element: Element) -> bool:
        """Check if the element found with ia is probable or not"""
        # If the new element is the same as the old one, it's not the right one
        element_css_selector = await self.get_css_selector_from_element(element)

        if not await self.check_css_selector_validity(element_css_selector):
            self.logger.debug("The css selector is not valid")
            return False

        if element_registry.get("element") == element_css_selector:
            self.logger.debug("The new css selector found is the same as the old css selector.")
            return False

        if element_registry.get("type") == "text":
            element_text = await self.get_text(element=element)
            system_prompt = "You need to check if the text found match a description. The context is a job offer. You need to answer with a probability. Look in a company database to find out. The output format must be a **int** only (from 0 to 100)"
            user_prompt = "Does the text {} match the description {}?".format(element_text, element_registry.get("description"))
            answer = await self.ia_web_analyzer.ask(system_prompt, user_prompt)
            match = re.search(r"\b(\d{1,3})\b", answer)
            if match and int(match.group(1)) > 50:
                return True
            elif match and int(match.group(1)) < 50:
                return False
            else:
                raise ValueError("The ia did not answer the question with int in get_element_probability")
        elif element_registry.get("type") in ("checkbox", "input_text"):
            # The element must be an input tag element
            potential_input = await self.define_main_tag_element(element)
            if potential_input == "input":
                return True
            else:
                return False
        elif element_registry.get("type") == "button":
            # The element must be an input tag element
            potential_input = await self.define_main_tag_element(element)
            if potential_input == "button":
                return True
            else:
                return False
        elif element_registry.get("type") == "select":
            # The element must be an input tag element
            potential_input = await self.define_main_tag_element(element)
            if potential_input == "select":
                return True
            else:
                return False
        else:
            return True

    @AuxilimErrorManagement.safe_ai_action("use_browser_use_to_find_element")
    async def use_browser_use_to_find_element(self, element_registry: dict) -> Element | None:
        """Use the browser use to find element"""
        # Retrieve the current step, require for browser_use
        data = self.json_registry.find_step_location(element_registry.get("key"))
        if data.get("workflow") == "search":
            results = await self.browser_use_wrapper.run_search_task(element_registry, self.browser)
        elif data.get("workflow") == "info":
            results = await self.browser_use_wrapper.run_info_task(element_registry, self.browser)
        elif data.get("workflow") == "apply":
            results = await self.browser_use_wrapper.run_apply_task(element_registry, self.browser)
        else:
            raise ValueError("The workflow must be search, info, search or apply")

        element_tag_html = results.get("element")
        css_selector = await self.get_css_selector_from_element(element_tag_html)
        self.logger.debug("The new css selector found with browser_use: {}".format(css_selector))
        element = self.page.get_elements_by_css_selector(css_selector)
        if element and await self.get_element_probability(element_registry, element):
            self.json_registry.set_element_registry_from_step(element_registry.get("key"), css_selector)
            self.json_registry.set_status_registry(element_registry.get("key"), "success")
            self.logger.debug("A new Element has been created with use_browser_use_to_find_element: {}".format(css_selector))
            return element
        else:
            self.logger.debug("The new selector found is not trusted. analyze_specific_element fail to find the element")
            return None

    @AuxilimErrorManagement.safe_ai_action("use_ia_web_analyzer_to_find_element")
    async def use_ia_web_analyzer_to_find_element(self, element_registry: dict, element_format: str) -> Element |list[Element]| None:
        """Use the ia web analyzer to find element. The format is either element or list"""

        # Find the main element
        main_element_html = await self.get_main_element_html(element_registry)
        tag_element_data = await self.ia_web_analyzer.analyze_specific_element(element_registry.get("description"), main_element_html)
        self.logger.debug("A new tag element has been found with analyze_specific_element: {}".format(tag_element_data))
        css_selector = await self.get_css_selector_from_element(tag_element_data.get("element"))
        element_list = await self.page.get_elements_by_css_selector(css_selector)
        if element_format == "str":
            # If the element is not unique, an index should be found
            if len(element_list) != 1:
                element = await self.determine_element_from_list_with_ia(element_list, element_registry)
            else:
                element = element_list[0]
                self.json_registry.set_order_registry(element_registry.get("key"), "0")
            # Using ia to check if the element is valid
            if await self.get_element_probability(element_registry, element):
                self.json_registry.set_element_registry_from_step(element_registry.get("key"), css_selector)
                self.json_registry.set_status_registry(element_registry.get("key"), "success")
                self.logger.debug("A new selector has been created with use_ia_web_analyzer_to_find_element: {}".format(css_selector))
                return element
            else:
                self.logger.debug("The new selector found is not trusted. analyze_specific_element fail to find the element.")
                return None
        else:
            # The requirement element should be a list of element
            if await self.get_element_probability(element_registry, element_list[0]):
                self.json_registry.set_element_registry_from_step(element_registry.get("key"), css_selector)
                self.json_registry.set_status_registry(element_registry.get("key"), "success")
                self.logger.debug("A new selector has been created with analyze_specific_element: {}".format(css_selector))
                return element_list
            else:
                self.logger.debug("The new selector list found is not trusted. analyze_specific_element fail to find the elements.")
                return None

    @AuxilimErrorManagement.safe_ai_action("get_element")
    async def get_element(self, element_registry: dict, required: bool = True) -> Element | None:
        """Try to find a browser_use element, first with css selector, then with ia"""
        # The selectors are stored id element_registry.json and get_elements_by_css_selector does not require ia
        # This solution will must be prioritized because it cost nothing

        await self.wait_for_selector_js(element_registry.get("element"))
        elements = await self.page.get_elements_by_css_selector(element_registry.get("element"))
        if len(elements) == 1:
            self.logger.debug("Success to find the element {} by css_selector".format(element_registry.get("key")))
            return elements[0]
        elif len(elements) > 1:
            # In this case, either the order is already present and will be used, or an IA will try to find it
            if element_registry.get("order") != "0":
                self.logger.debug("Success to find the element {} by css_selector".format(element_registry.get("key")))
                return elements[int(element_registry.get("order")) - 1]
            else:
                element = await self.determine_element_from_list_with_ia(elements, element_registry)
                if element:
                    return element
        else:
            # The css selector has not been found, the ia is required to find out
            self.logger.debug("Fail to find the element {} with get_elements_by_css_selector".format(element_registry.get("key")))

        # The required params referred to an element that might not exist, no IA research will be started if no element
        # has been found
        if not required:
            self.logger.debug("The element {} has not been found, and is not required".format(element_registry.get("key")))
            return None

        # The selectors will use get_element_by_prompt that require ia usage
        element = await self.page.get_element_by_prompt(element_registry.get("description"), llm=self.llm_model)
        if element:
            if await self.get_element_probability(element_registry, element):
                selector = await self.get_css_selector_from_element(element)
                self.json_registry.set_order_registry(element_registry.get("key"), "0")
                self.json_registry.set_element_registry_from_step(element_registry.get("key"), selector)
                self.json_registry.set_status_registry(element_registry.get("key"), "success")
                self.logger.debug("A new selector has been created with get_element_by_prompt: {}".format(selector))
                return element
            else:
                self.logger.debug("The new selector found is not trusted. get_element_by_prompt fail to find the element")
        else:
            self.logger.debug("Unable to find an element with get_element_by_prompt.")

        analyzer_element = await self.use_ia_web_analyzer_to_find_element(element_registry, "str")
        if analyzer_element:
            return analyzer_element
        else:
            # There is no options to found the element, sending an error message to the server to solve it manually
            self.logger.debug("Unable to find an element with IA.")
            raise ElementNotFoundError("No Element found in get_element",
                                       element_registry.get("key"),
                                       extract_job_id(await self.page.get_url()),
                                       os.path.join('logs', 'auxilim_node.log'))

    @AuxilimErrorManagement.safe_ai_action("get_elements")
    async def get_elements(self, element_registry: dict) -> List[Element] | None:
        """Find a list of browser_use elements, with css selector or with ia"""
        # The selectors are stored id element_registry.json and get_elements_by_css_selector does not require ia
        # This solution will must be prioritized because it cost nothing
        await self.wait_for_selector_js(element_registry.get("element"))
        elements = await self.page.get_elements_by_css_selector(element_registry.get("element"))
        if len(elements) > 0:
            self.logger.debug("Success to find the element list {} by css_selector".format(element_registry.get("key")))
            return elements
        else:
            self.logger.debug("The selector {} is not available, trying to use the ia".format(element_registry.get("element")))

        # The selectors will use get_element_by_prompt that require ia usage
        element = await self.page.get_element_by_prompt(element_registry.get("description"), llm=self.llm_model)
        if element:
            if await self.get_element_probability(element_registry, element):
                css_selector = await self.get_css_selector_from_element(element)
                self.json_registry.set_element_registry_from_step(element_registry.get("key"), css_selector)
                self.json_registry.set_status_registry(element_registry.get("key"), "success")
                self.logger.debug("A new selector has been created with get_element_by_prompt: {}".format(css_selector))
                return await self.page.get_elements_by_css_selector(css_selector)
            else:
                self.logger.debug(
                    "The new selector found is not trusted. get_element_by_prompt fail to find the element")

        analyzer_element = await self.use_ia_web_analyzer_to_find_element(element_registry, "list")
        if analyzer_element:
            return analyzer_element
        else:
            # There is no options to found the element, sending an error message to the server to solve it manually
            raise ElementNotFoundError("No Element found in get_elements",
                                       element_registry.get("key"),
                                       extract_job_id(self.page.get_url),
                                       os.path.join('logs', 'auxilim_node.log'))

    @AuxilimErrorManagement.safe_ai_action("extract_questions_content")
    async def extract_questions_content(self) -> list:
        prompt = "Extract all form questions from the page, including the question text, type (text, radio, checkbox, select), and options if applicable."
        return await self.page.extract_content(prompt=prompt, structured_output=PageQuestions, llm=self.llm_model)

    @AuxilimErrorManagement.safe_ai_action("extract_job_offer_list")
    async def extract_job_offer_list(self) -> list:
        prompt = "Extract all form job offer container from the result page, including the title, the location and the url "
        return await self.page.extract_content(prompt=prompt, structured_output=JobOfferList, llm=self.llm_model)

    @AuxilimErrorManagement.safe_ai_action("extract_job_offer_title")
    async def extract_job_offer_title(self) -> str:
        prompt = "Get the html tag element of title of the job offer"
        return await self.page.extract_content(prompt=prompt, structured_output=JobOffer, llm=self.llm_model)
    # ---------------------------------------
    # NAVIGATION
    # ---------------------------------------
    async def go_to(self, url: str):
        """Navigate to a url if not already on it"""
        if await self.page.get_url() != url:
            await self.page.goto(url)
            await self.wait_for_page_load(4000)
            self.logger.debug("Redirecting to the url {}".format(await self.page.get_url()))
            await asyncio.sleep(2)

    async def close(self):
        """Close the browser session"""
        if self.browser:
            await self.browser.stop()

    # ---------------------------------------
    # INTERACTIONS
    # ---------------------------------------
    @AuxilimErrorManagement.safe_web_action("click")
    async def click(self, element_registry: dict) -> bool:
        """Click on a browser_use element"""
        element = await self.get_element(element_registry)
        if element:
            # Checking if there is a web element that cover the button
            result = str_to_dict(await self.is_element_covered(element))
            if result.get("is_covered"):
                self.logger.debug("The element is covered with {}".format(result.get("covering")))
                if await self.click_js(element):
                    self.logger.debug("The element {} has been clicked with js.".format(element_registry.get("key")))
                    await self.wait_for_page_load(4000)
                    return True
                else:
                    return False
            else:
                # The click method in browser use does not return anything, assuming it's true
                await element.click()
                self.logger.debug("The element {} has been clicked with browser_use".format(element_registry.get("key")))
                await self.wait_for_page_load(4000)
                return True

        else:
            self.logger.error(f"Impossible de cliquer : {element_registry.get('element')} non trouvé.")
            return False

    @AuxilimErrorManagement.safe_web_get_text("get_text")
    async def get_text(self, element_registry: dict = None, element: Element = None, required : bool = True) -> str:
        """Get the visible text of a browser_use element using JavaScript, with deeper traversal support."""
        # Trouver l'élément
        if not element and element_registry:
            element = await self.get_element(element_registry, required)
            if not element:
                self.logger.debug(f"Element {element_registry.get('element')} not found.")
                return ""

        # Récupérer l’objectId CDP
        object_id = await element._get_remote_object_id()
        if not object_id:
            raise Exception("Aucun objectId trouvé pour l’élément CDP")

        # Exécuter un script dans le navigateur pour extraire le texte visible
        result = await element._client.send.Runtime.callFunctionOn(
            params={
                "functionDeclaration": """
                    function() {
                        // Fonction pour vérifier la visibilité
                        function isVisible(el) {
                            if (!el) return false;
                            const style = window.getComputedStyle(el);
                            return !(style.display === 'none' || style.visibility === 'hidden' || style.opacity === '0');
                        }

                        // Fonction récursive pour extraire le texte visible
                        function extractText(el) {
                            if (!el || !isVisible(el)) return '';
                            let text = '';

                            // Cas direct : innerText si défini
                            if (el.innerText && el.innerText.trim()) {
                                return el.innerText.trim();
                            }

                            // Parcourir les nœuds enfants si pas d'innerText
                            for (const node of el.childNodes) {
                                if (node.nodeType === Node.TEXT_NODE) {
                                    text += node.textContent.trim() + ' ';
                                } else if (node.nodeType === Node.ELEMENT_NODE && isVisible(node)) {
                                    text += extractText(node) + ' ';
                                }
                            }
                            return text.trim();
                        }

                        // Essayer d'abord innerText global, sinon exploration complète
                        const t1 = this.innerText?.trim() || '';
                        const t2 = extractText(this);
                        return t1 || t2 || this.getAttribute('aria-label') || '';
                    }
                """,
                "objectId": object_id,
                "returnByValue": True,
            },
            session_id=element._session_id,
        )

        return result.get("result", {}).get("value", "") or ""

    @AuxilimErrorManagement.safe_web_action("fill_text")
    async def fill_text(self, value: str, element_registry: dict = None, element: Element = None) -> bool:
        """Fill a text field in a browser_use element"""
        if not element and element_registry:
            element = await self.get_element(element_registry)
        if element:
            await element.fill(value)
            self.logger.debug("Success to fill the text field.")
            return True
        else:
            self.logger.error(f"Unable to fill the text field. The element has not been found.")
            return False

    @AuxilimErrorManagement.safe_web_action("fill_button")
    async def fill_button(self, element_registry: dict = None, element: Element = None) -> bool:
        """Fill a button in a browser_use element"""
        if not element and element_registry:
            element = await self.get_element(element_registry)
        if element:
            # Check if the element is already checked
            if await self.is_button_checked(element):
                self.logger.debug("The button is already enabled")
                return True
            else:
                self.logger.debug("The element is not enabled. It will receive a click.")
                button_tag = await self.get_child_element_css_selector(element, "button")
                button_element = await self.page.get_elements_by_css_selector(button_tag)
                if len(button_element) != 1:
                    self.logger.error(f"There is multiple button is the element, unable to fill the button.")
                    return False
                else:
                    button_element = button_element[0]
                    await button_element.click()
                    self.logger.debug("Success to fill the button.")
                    return True
        else:
            self.logger.error(f"Unable to fill the button. The element has not been found.")
            return False

    @AuxilimErrorManagement.safe_web_action("fill_checkbox")
    async def fill_checkbox(self, element_registry: dict, value: bool) -> bool:
        """Fill a checkbox in a browser_use element according to the params value"""
        element = await self.get_element(element_registry)
        if element:
            await element.check()
            self.logger.debug("Success to fill the checkbox.")
            return True
        else:
            self.logger.error(f"Unable to find the checkbox element.")
            return False

    @AuxilimErrorManagement.safe_web_action("fill_number")
    async def fill_number(self, element_registry: dict, value: int) -> bool:
        """Fill a numeric field in a browser_use element according"""
        element = await self.get_element(element_registry)
        if element:
            await element.fill(str(value))
            return True
        else:
            return False

    @AuxilimErrorManagement.safe_web_action("fill_date")
    async def fill_date(self, element_registry: dict, date_str: str) -> bool:
        """Fill a date field in a browser_use element"""
        element = await self.get_element(element_registry)
        if element:
            await element.fill(date_str)
            return True
        else:
            return False

    @AuxilimErrorManagement.safe_web_action("fill_select")
    async def fill_select(self, value: str, element_registry: dict = None, element: Element = None) -> bool:
        """Fill a select element in a browser_use element"""
        if not element and element_registry:
            element = await self.get_element(element_registry)

        if element:
            await self.select_by_text(element, value)
            return True
        else:
            return False

    async def upload_file(self, element_registry: dict, file_path: str) -> bool:
        """Upload a file to a browser_use element"""
        element = await self.get_element(element_registry)
        if element:
            await self.upload_files_via_cdp(element, [file_path])
            #await self.browser_use_wrapper.run_upload_task(file_path, 0, self.browser)
            #await element.set_input_files(file_path)
            return True
        else:
            return False


