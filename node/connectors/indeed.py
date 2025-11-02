from playwright.async_api import async_playwright
from node.tools.json_registry import JsonRegistry
from ..ia.browser_use_wrapper import BrowserUseWrapper

class IndeedConnector:
    site = "https://www.indeed.com"

    def __init__(self, registry: JsonRegistry):
        self.registry = registry
        self.ia_agent = BrowserUseWrapper()

    async def search(self, query: str, limit: int = 5):
        async with async_playwright() as p:
            browser = await p.chromium.launch(headless=True)
            page = await browser.new_page()
            await page.goto(self.site)

            # Récupérer sélecteurs depuis le registry
            search_input = self.registry.get_selector(self.site, "search_input")
            search_button = self.registry.get_selector(self.site, "search_button")
            result_card = self.registry.get_selector(self.site, "search_result")

            try:
                # Utilisation des sélecteurs connus
                await page.fill(search_input, query)
                await page.click(search_button)
                await page.wait_for_load_state("domcontentloaded")

                await page.wait_for_selector(result_card, timeout=5000)
                cards = await page.query_selector_all(result_card)
                jobs = []
                for c in cards[:limit]:
                    title = await c.query_selector_eval("h2 a", "el => el.innerText") if await c.query_selector("h2 a") else None
                    company = await c.query_selector_eval(".companyName", "el => el.innerText") if await c.query_selector(".companyName") else None
                    location = await c.query_selector_eval(".companyLocation", "el => el.innerText") if await c.query_selector(".companyLocation") else None
                    jobs.append({"title": title, "company": company, "location": location})

                await browser.close()
                return jobs

            except Exception as e:
                print(f"[IndeedConnector] Échec selectors registry: {e}")
                print("[IndeedConnector] → Passage en fallback IA")

                # IA trouve les bons éléments + résultats
                task = (
                    f"Ouvre indeed.com, cherche '{query}'. "
                    f"Identifie les sélecteurs CSS pour le champ recherche, le bouton de validation et les résultats. "
                    f"Retourne les 5 premières offres (titre, entreprise, lieu) + propose les nouveaux sélecteurs au format JSON."
                )
                result = await self.ia_agent.run_task(task)
                await browser.close()

                # ⚠️ Ici : parser le JSON renvoyé par browser-use
                import json
                parsed = json.loads(result)

                # Mettre à jour le registry avec les sélecteurs proposés
                if "selectors" in parsed:
                    for role, selector in parsed["selectors"].items():
                        self.registry.update_selector(self.site, role, selector)

                return parsed.get("jobs", [])
