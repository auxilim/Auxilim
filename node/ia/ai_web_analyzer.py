import json
import re
from logging import Logger
from typing import Dict, Any, List
import tiktoken
from node.ia.ai_model_management import AiModelManagement
from node.tools.json_registry import JsonRegistry


class AIWebAnalyzer:
    """
    Classe pour analyser du HTML avec différents modèles IA.
    """

    def __init__(self, logger: Logger):
        self.logger = logger
        self.model_manager = AiModelManagement(self.logger)
        self.llm_model = self.model_manager.get_chat_model()
        self.model_name = self.model_manager.get_model_name()
        self.json_registry = JsonRegistry()
        self.max_tokens = 30000
        self.encoding = tiktoken.encoding_for_model(self.model_name)

    def ask(self, system_prompt: str, user_prompt: str) -> str:
        # Cas 1 — SDK OpenAI officiel
        if hasattr(self.llm_model, "chat"):
            response = self.llm_model.chat.completions.create(
                model=self.model_name,
                messages=[
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": user_prompt},
                ],
                temperature=0,
            )
            return response.choices[0].message.content.strip()

        # Cas 2 — LangChain ChatOpenAI
        elif hasattr(self.llm_model, "invoke"):
            response = self.llm_model.invoke([
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ])
        else:
            raise TypeError("Unsupported AI system prompt.")

        if type(response) == str:
            return response
        elif hasattr(response, "content"):
            return response.content.strip()
        else:
            raise ValueError("The output format of ask if not what expected")

    def chunk_text(self, text: str):
        """Découpe un texte en morceaux de max_tokens"""
        tokens = self.encoding.encode(text)
        for i in range(0, len(tokens), self.max_tokens):
            yield self.encoding.decode(tokens[i:i+self.max_tokens])

    def clean_json_response(self, response: str) -> str:
        """
        Nettoie la réponse brute de l'IA pour ne garder qu'un JSON valide.
        Supprime les blocs de type ```json ... ``` ou les caractères parasites autour.
        """
        # Supprimer les balises markdown ```json ... ```
        cleaned = re.sub(r"^```json\s*", "", response.strip(), flags=re.IGNORECASE)
        cleaned = re.sub(r"```$", "", cleaned).strip()

        # Supprimer d'éventuels guillemets englobants
        if cleaned.startswith('"') and cleaned.endswith('"'):
            cleaned = cleaned[1:-1]

        return cleaned

    def analyze_html(self, html: str, instruction: str) -> dict:
        """
        Découpe le HTML, envoie chaque morceau au modèle et retourne un seul JSON exploitable.
        Si plusieurs chunks renvoient le même JSON, on garde le premier unique.
        """
        seen = set()
        final_json = None

        for i, chunk in enumerate(self.chunk_text(html)):
            print(f"🔹 Traitement du chunk {i+1}")
            system_prompt = self.json_registry.get_prompt("default")
            user_prompt = f"{instruction}\n\nHere is the HTML chunk:\n{chunk}"
            response = self.ask(system_prompt, user_prompt)
            cleaned = self.clean_json_response(response)
            try:
                parsed = json.loads(cleaned)

                # On déduplique en comparant le texte JSON canonique
                canonical = json.dumps(parsed, sort_keys=True)
                if canonical not in seen:
                    seen.add(canonical)
                    final_json = parsed  # garde le dernier unique trouvé

            except json.JSONDecodeError:
                print(f"⚠️ Erreur JSON sur le chunk {i+1}, contenu ignoré:\n{response[:200]}...")

        if final_json is None:
            raise ValueError("❌ Aucun JSON valide n’a été renvoyé.")

        return final_json

    def merge_results(self, partial_results: List[str]) -> str:
        """
        Combine les résultats partiels en une seule structure (ici un simple concat).
        Tu pourrais parser du JSON et fusionner proprement.
        """
        return "\n".join(partial_results)

    def analyze_search_html(self, site: str, html_content: str) -> Dict[str, Any]:
        search_prompt = self.json_registry.get_prompt("search")
        output_required = self.json_registry.get_workflow_registry(site, "search")
        instructions = search_prompt.format(output=output_required)
        return self.analyze_html(html_content, instructions)

    def parse_element(self, html_list: str, description: str) -> str:
        element_parse_prompt = self.json_registry.get_prompt("element_parse")
        system_prompt = element_parse_prompt.format(description=description)
        user_prompt = "This is the list of the web element {}".format(html_list)
        return self.ask(system_prompt, user_prompt)

    def analyze_apply_html(self, site: str, html_content: str) -> Dict[str, Any]:
        apply_prompt = self.json_registry.get_prompt("apply")
        output_required = self.json_registry.get_workflow_registry(site, "apply")
        instructions = apply_prompt.format(output=output_required)
        return self.analyze_html(html_content, instructions)

    def analyze_info_html(self, site: str, html_content: str) -> Dict[str, Any]:
        apply_prompt = self.json_registry.get_prompt("info")
        output_required = self.json_registry.get_workflow_registry(site, "info")
        instructions = apply_prompt.format(output=output_required)
        return self.analyze_html(html_content, instructions)

    def analyze_specific_element(self, description: str, html_content: str) -> Dict[str, Any]:
        prompt = self.json_registry.get_prompt("specific_tag_element_search")
        instructions = prompt.format(description=description)
        return self.analyze_html(html_content, instructions)