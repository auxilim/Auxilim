import re
from pathlib import Path
from pdfminer.high_level import extract_text

import spacy

class ResumeParser:
    def __init__(self, model="fr_core_news_sm"):
        self.nlp = spacy.load(model)

    # -------- PDF --------
    def read_pdf(self, pdf_path: str) -> str:
        return extract_text(pdf_path)

    # -------- EMAIL --------
    def extract_email(self, text: str) -> str | None:
        match = re.search(r"[\w\.-]+@[\w\.-]+\.\w+", text)
        return match.group(0) if match else None

    # -------- TÉLÉPHONE --------
    def extract_phone(self, text: str) -> str | None:
        match = re.search(
            r"(\+33\s?|0)([1-9])([\s.-]?\d{2}){4}",
            text
        )
        return match.group(0) if match else None

    # -------- PRÉNOM + NOM --------
    def extract_first_last_name(self, text: str) -> tuple[str | None, str | None]:
        """
        Heuristique :
        - on regarde d'abord les PERSON détectées par spaCy
        - on prend la première PERSON "courte"
        """
        doc = self.nlp(text[:1000])  # début du CV

        for ent in doc.ents:
            if ent.label_ == "PER":
                parts = ent.text.strip().split()
                if len(parts) >= 2:
                    return parts[0], " ".join(parts[1:])
                elif len(parts) == 1:
                    return parts[0], None

        return None, None

    # -------- ADRESSE POSTALE --------
    def extract_address(self, text: str) -> str | None:
        """
        Recherche une adresse de type :
        12 rue de la Paix
        5 avenue Victor Hugo
        """
        pattern = r"\d{1,4}\s+(rue|avenue|av\.|boulevard|bd|chemin|impasse|place)\s+[^\n,]+"
        match = re.search(pattern, text, re.IGNORECASE)
        return match.group(0).strip() if match else None

    # -------- VILLE --------
    def extract_city(self, text: str) -> str | None:
        """
        Ville souvent après un code postal
        Exemple : 75001 Paris
        """
        match = re.search(r"\b\d{5}\s+([A-Za-zÀ-ÖØ-öø-ÿ\- ]+)", text)
        return match.group(1).strip() if match else None

    # -------- SCAN GLOBAL --------
    def scan(self, pdf_path: str) -> dict:
        text = self.read_pdf(pdf_path)

        first_name, last_name = self.extract_first_last_name(text)

        return {
            "first_name": first_name,
            "last_name": last_name,
            "email": self.extract_email(text),
            "phone": self.extract_phone(text),
            "address": self.extract_address(text),
            "city": self.extract_city(text),
        }
