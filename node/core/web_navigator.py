import asyncio
import json
import re
import time
from browser_use import Browser
from browser_use.actor import Element
from bs4 import BeautifulSoup, Tag
from pydantic import BaseModel
from typing import List, Optional, Any

from node.ia.ai_model_management import AiModelManagement
from node.ia.browser_use_wrapper import BrowserUseWrapper
from node.tools.json_registry import JsonRegistry
from node.tools.tools import minify_html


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
    def __init__(self, user_data_dir, headless, logger, ia_web_analyzer):
        """
        :param user_data_dir: folder for cookies storage
        :param headless: if true the browser will show up, else regular browser windows open
        :param logger: instance of the logger
        :param ia_web_analyzer: instance of the ia web analyzer, to analyze the html content
        """
        self.user_data_dir = user_data_dir
        self.headless = headless
        self.logger = logger
        self.json_registry = JsonRegistry()
        self.model_manager = AiModelManagement()
        self.llm_model = self.model_manager.get_chat_model()
        self.browser_use_wrapper = BrowserUseWrapper(self.logger, self.headless, self.user_data_dir)
        self.ia_web_analyzer = ia_web_analyzer
        self.browser = None
        self.session = None
        self.page = None

    # ---------------------------------------
    # INITIALISATION
    # ---------------------------------------
    async def start(self):
        # Start an instance of browser use browser
        self.browser = Browser(user_data_dir=self.user_data_dir, headless=self.headless)
        await self.browser.start()
        self.page = await self.browser.new_page()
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

    async def get_css_selector_from_element(self, element: "Element | Tag | str") -> str | None:
        """
        Generate a robust CSS selector from either a browser_use Element or a local HTML tag.
        Supports:
          - browser_use.Element (async, needs CDP access)
          - bs4.Tag or HTML string (local parsing)
        """
        try:
            # --- Case 1: if it's already a BeautifulSoup Tag or raw HTML ---
            if isinstance(element, Tag) or isinstance(element, str):
                if isinstance(element, str):
                    soup = BeautifulSoup(element, "html.parser")
                    element = soup.find()  # take the first tag if raw HTML

                node_name = element.name.lower()
                attr_dict = element.attrs or {}

            # --- Case 2: browser_use.Element ---
            else:
                await element._client.send.DOM.getDocument(params={"depth": 0}, session_id=element._session_id)
                node_id = await element._get_node_id()
                if not node_id:
                    return None

                node_info = await element._client.send.DOM.describeNode(
                    params={"nodeId": node_id, "depth": 0},
                    session_id=element._session_id,
                )
                node = node_info.get("node", {})
                node_name = node.get("nodeName", "").lower()
                attrs = node.get("attributes", [])
                attr_dict = {attrs[i]: attrs[i + 1] for i in range(0, len(attrs), 2)} if attrs else {}

            # ---------------------
            #  CSS generation logic
            # ---------------------

            # 1️⃣ Use ID if available
            if "id" in attr_dict:
                return f"{node_name}#{attr_dict['id']}"

            # 2️⃣ Use classes (filter dynamic)
            elif "class" in attr_dict:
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

                # if all classes are dynamic → fallback
                if not filtered_classes:
                    stable_fragments = [c for c in all_classes if re.search(r"[a-z]{3,}", c)]
                    if stable_fragments:
                        selector = f"{node_name}[class*=\"{stable_fragments[0]}\"]"
                    else:
                        selector = node_name

                return selector

            # 3️⃣ Fallbacks
            elif "name" in attr_dict:
                return f"{node_name}[name='{attr_dict['name']}']"
            elif "data-testid" in attr_dict:
                return f"{node_name}[data-testid='{attr_dict['data-testid']}']"
            elif "aria-label" in attr_dict:
                return f"{node_name}[aria-label='{attr_dict['aria-label']}']"

            # 4️⃣ Last fallback: tag name
            else:
                return node_name

        except Exception as e:
            self.logger.warning(f"Unable to generate CSS selector: {e}")
            return None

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
            except Exception:
                return ''

        except Exception:
            return ''

    async def determine_element_from_list_with_ia(self, elements: list[Element], element_registry: dict) -> Element:
        """This method will determine which element is the most probable from a list"""
        html_content_element = [await self.get_outer_html_from_element(element) for element in elements]
        index = self.ia_web_analyzer.parse_element(str(html_content_element), element_registry.get("description"))
        self.logger.debug("According to the ia model, the right element is in index: " + str(index))
        self.json_registry.set_order_registry(element_registry.get("key"), index)
        return elements[int(index)]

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
        classes = html_element.get("class", [])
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

    async def separate_question_from_answer_field(self, element: Element, job_board: str, question_type: str) -> tuple[Any, Any]:
        """This method will take the element and separate the question to the answer field"""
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
        else:
            return {None, None}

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
        js_function = f"function(...args) {{ return ({page_function})(this, ...args); }}"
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

    async def evaluate(self, page_function: str, *args) -> str:
        """Execute javascript on a page (Reproduction of page.evalutate from browser_use but without print"""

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

            # Join results with semi colons
            return ";".join(filtered_texts)

        else:
            return "none"

    def get_element_probability(self, element: Element, element_registry: dict) -> bool:
        """Check if the element found with ia is probable or not"""
        # If the new element is the same as the old one, it's not the right one
        element_css_selector = self.get_css_selector_from_element(element)
        if element_registry.get("element") == element_css_selector:
            self.logger.debug("The new css selector found is the same as the old css selector.")
            return False

        if element_registry.get("type") == "text":
            element_text = self.get_text(element=element)
            system_prompt = "You need to check if the text found match a description. The context is a job offer. You need to answer with a probability"
            user_prompt = "Does the text {} match the description {}?".format(element_text, element_registry.get("description"))
            answer = self.ia_web_analyzer.ask(system_prompt, user_prompt)
            if int(answer) > 70:
                return True
            else:
                return False
        else:
            return True

    async def use_browser_use_to_find_element(self, element_registry: dict) -> Element:
        """Use the browser use to find element"""
        # Retrieve the current step, require for browser_use
        data = self.json_registry.find_step_location(element_registry.get("key"))
        if data.get("workflow") == "search":
            results = await self.browser_use_wrapper.run_info_task(data.get("job_board"), self.browser)
        elif data.get("workflow") == "info":
            results = await self.browser_use_wrapper.run_info_task(data.get("job_board"), self.browser)
        elif data.get("workflow") == "apply":
            results = await self.browser_use_wrapper.run_info_task(data.get("job_board"), self.browser)
        else:
            raise ValueError("The workflow must be search, info, search or apply")

    async def get_element(self, element_registry: dict) -> Element | None:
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

        # The selectors will use get_element_by_prompt that require ia usage
        element = await self.page.get_element_by_prompt(element_registry.get("description"), llm=self.llm_model)
        if element:
            if self.get_element_probability(element, element_registry):
                selector = await self.get_css_selector_from_element(element)
                self.json_registry.set_element_registry_from_step(element_registry.get("key"), selector)
                self.json_registry.set_element_registry_from_step(element_registry.get("status"), "success")
                self.logger.debug("A new selector has been created with get_element_by_prompt: {}".format(selector))
                return element
            else:
                self.logger.debug("The new selector found is not trusted. get_element_by_prompt fail to find the element")

        # Analyze the html content to get the tag of the element
        html_content = await self.get_html()
        mini_content = minify_html(html_content)
        tag_element = self.ia_web_analyzer.analyze_specific_element(element_registry.get("description"), mini_content)
        self.logger.debug("A new tag element has been created with analyze_specific_element: {}".format(tag_element))
        css_selector = await self.get_css_selector_from_element(tag_element)
        element = await self.page.get_elements_by_css_selector(css_selector)
        if element and self.get_element_probability(element, element_registry.get("description")):
            self.json_registry.set_element_registry_from_step(element_registry.get("key"), css_selector)
            self.json_registry.set_element_registry_from_step(element_registry.get("status"), "success")
            self.logger.debug("A new selector has been created with analyze_specific_element: {}".format(css_selector))
            return element
        else:
            self.logger.debug("The new selector found is not trusted. analyze_specific_element fail to find the element")

        # Use browser_use directly to get the missing element


    async def get_elements(self, element_registry: dict) -> List[Element] | None:
        """Find a list of browser_use elements, with css selector or with ia"""
        try:
            # The selectors are stored id element_registry.json and get_elements_by_css_selector does not require ia
            # This solution will must be prioritized because it cost nothing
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
            # The selectors will use get_elements_by_prompt that require ia usage
            element = await self.page.get_element_by_prompt(element_registry.get("description"), llm=self.llm_model)
            if element:
                selector = await self.get_css_selector_from_element(element)
                self.json_registry.set_element_registry_from_step(element_registry.get("key"), selector)
                self.logger.debug("A new selector has been created: {}".format(selector))
                return await self.page.get_elements_by_css_selector(element_registry.get("element"))
            else:
                self.logger.error("Unable to find the element {} with get_element_by_prompt".format(element_registry.get("key")))
                return []
        except Exception as error:
            self.handle_elements_error(element_registry, str(error))
            return []

    async def extract_questions_content(self) -> list:
        prompt = "Extract all form questions from the page, including the question text, type (text, radio, checkbox, select), and options if applicable."
        return await self.page.extract_content(prompt=prompt, structured_output=PageQuestions, llm=self.llm_model)

    async def extract_job_offer_list(self) -> list:
        prompt = "Extract all form job offer container from the result page, including the title, the location and the url "
        return await self.page.extract_content(prompt=prompt, structured_output=JobOfferList, llm=self.llm_model)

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
    async def click(self, element_registry: dict) -> bool:
        """Click on a browser_use element"""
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
        """Get the text of a browser_use element using javascript"""
        try:
            # Find the element from element_registry
            if not element and element_registry:
                element = await self.get_element(element_registry)
                if not element:
                    self.logger.debug("Element {} not found.".format(element_registry.get("element")))
                    return ""

            # Get the object id
            object_id = await element._get_remote_object_id()
            if not object_id:
                raise Exception("Aucun objectId trouvé pour l’élément CDP")

            # Execute javascript on the element
            # The text that are visually hidden will be removed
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
        """Fill a text field in a browser_use element"""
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
        """Fill a button in a browser_use element"""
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
        """Fill a checkbox in a browser_use element according to the params value"""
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
        """Fill a numeric field in a browser_use element according"""
        try:
            elem = await self.get_element(element_registry)
            if elem:
                await elem.fill(str(value))
        except Exception as e:
            self.handle_elements_error(element_registry, str(e))

    async def fill_date(self, element_registry: dict, date_str: str):
        """Fill a date field in a browser_use element"""
        try:
            elem = await self.get_element(element_registry)
            if elem:
                await elem.fill(date_str)
        except Exception as e:
            self.handle_elements_error(element_registry, str(e))

    async def fill_select(self, value: str, element_registry: dict = None, element: Element = None) -> bool:
        """Fill a select element in a browser_use element"""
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

    async def upload_file(self, element_registry: dict, file_path: str):
        """Upload a file to a browser_use element"""
        try:
            elem = await self.get_element(element_registry)
            if elem:
                await elem.set_input_files(file_path)
        except Exception as e:
            self.handle_elements_error(selector, str(e))

