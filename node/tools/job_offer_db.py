import sqlite3
from typing import Optional, Dict, Any, List

class JobOfferDB:
    def __init__(self):
        self.conn = sqlite3.connect("data/job_offers.db")
        self._create_table()

    def _create_table(self):
        """Create the table if it doesn't exist"""
        query = """
        CREATE TABLE IF NOT EXISTS job_offer (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            url TEXT NOT NULL,
            title TEXT,
            location TEXT,
            description TEXT,
            company TEXT,
            job_board TEXT,
            status TEXT,
            contract TEXT,
            missing_question TEXT,
            search_profile_id TEXT,
            created_date TEXT,
            appliance_date TEXT
        )
        """
        self.conn.execute(query)
        self.conn.commit()

    def add_offer(self, job_offer: Dict[str, Any]):
        """Insert a new job offer (or replace if id already exists)"""
        query = """
        INSERT OR REPLACE INTO job_offer (
            url, title, location, job_board, status, search_profile_id
        ) VALUES (?, ?, ?, ?, ?, ?)
        """
        self.conn.execute(query, (
            job_offer.get("url"),
            job_offer.get("title"),
            job_offer.get("location"),
            job_offer.get("job_board"),
            job_offer.get("status"),
            job_offer.get("search_profile_id"),
        ))
        self.conn.commit()

    def get_offer(self, offer_id: str) -> Optional[Dict[str, Any]]:
        """Retrieve a job offer by its id"""
        cursor = self.conn.execute("SELECT * FROM job_offer WHERE id = ?", (offer_id,))
        row = cursor.fetchone()
        if row:
            return dict(zip([col[0] for col in cursor.description], row))
        return None

    def get_offer_by_url(self, url: str) -> Optional[Dict[str, Any]]:
        """Retrieve a job offer by its id"""
        cursor = self.conn.execute("SELECT * FROM job_offer WHERE url = ?", (url,))
        row = cursor.fetchone()
        if row:
            return dict(zip([col[0] for col in cursor.description], row))
        return None

    def get_waiting_status_offer(self) -> List[Dict[str, Any]]:
        """Retrieve the job offers in waiting status"""
        cursor = self.conn.execute("SELECT * FROM job_offer WHERE status = ?", ("W",))
        rows = cursor.fetchall()
        return [dict(zip([col[0] for col in cursor.description], row)) for row in rows]

    def delete_offer(self, offer_id: str):
        """Delete a job offer by id"""
        self.conn.execute("DELETE FROM job_offer WHERE id = ?", (offer_id,))
        self.conn.commit()

    def get_all_offers(self) -> List[Dict[str, Any]]:
        """Retrieve all job offers"""
        cursor = self.conn.execute("SELECT * FROM job_offer")
        rows = cursor.fetchall()
        return [dict(zip([col[0] for col in cursor.description], row)) for row in rows]

    def get_open_offers(self) -> List[Dict[str, Any]]:
        cursor = self.conn.execute("SELECT * FROM job_offer jo where jo.status = 'O'")
        rows = cursor.fetchall()
        return [dict(zip([col[0] for col in cursor.description], row)) for row in rows]

    def update_offer_title(self, offer_id: str, title: str):
        query = "UPDATE job_offer SET title = ? WHERE id = ?"
        self.conn.execute(query, (title, offer_id))
        self.conn.commit()

    def update_offer_location(self, offer_id: str, location: str):
        query = "UPDATE job_offer SET location = ? WHERE id = ?"
        self.conn.execute(query, (location, offer_id))
        self.conn.commit()

    def update_offer_description(self, offer_id: str, description: str):
        query = "UPDATE job_offer SET description = ? WHERE id = ?"
        self.conn.execute(query, (description, offer_id))
        self.conn.commit()

    def update_offer_company(self, offer_id: str, company: str):
        query = "UPDATE job_offer SET company = ? WHERE id = ?"
        self.conn.execute(query, (company, offer_id))
        self.conn.commit()

    def update_offer_job_board(self, offer_id: str, job_board: str):
        query = "UPDATE job_offer SET job_board = ? WHERE id = ?"
        self.conn.execute(query, (job_board, offer_id))
        self.conn.commit()

    def update_offer_status(self, offer_id: str, status: str):
        query = "UPDATE job_offer SET status = ? WHERE id = ?"
        self.conn.execute(query, (status, offer_id))
        self.conn.commit()

    def update_offer_contract(self, offer_id: str, contract: str):
        query = "UPDATE job_offer SET contract = ? WHERE id = ?"
        self.conn.execute(query, (contract, offer_id))
        self.conn.commit()

    def update_offer_missing_questions(self, offer_id: str, question_key: str|None):
        query = "UPDATE job_offer SET missing_question = ? WHERE id = ?"
        self.conn.execute(query, (question_key, offer_id))
        self.conn.commit()
    
    def update_offer_appliance_date(self, offer_id: str, appliance_date: str|None):
        query = "UPDATE job_offer SET appliance_date = ? WHERE id = ?"
        self.conn.execute(query, (appliance_date, offer_id))
        self.conn.commit()

    def get_offer_missing_questions(self, offer_id: str) -> str|None:
        cursor = self.conn.execute("SELECT missing_question FROM job_offer WHERE id = ?", (offer_id,))
        row = cursor.fetchone()
        if row and row[0]:
            return row[0]
        else:
            return None

    def add_offer_missing_questions(self, url: str, question_key: str):
        # This method will add a question key, even if there is already one

        job_offer = self.get_offer_by_url(url)
        if job_offer:
            missing_questions_data = job_offer.get("missing_question")
            if missing_questions_data:
                missing_questions = missing_questions_data.split(";")
                missing_questions.append(question_key)
                self.update_offer_missing_questions(job_offer.get("id"), ";".join(missing_questions))
            else:
                self.update_offer_missing_questions(job_offer.get("id"), question_key)

    def remove_offer_missing_question(self, offer_id: str, question_key: str):
        """
        Supprime une question du champ 'missing_question' d'une offre.
        Si la liste devient vide, le champ est mis à NULL.
        """
        job_offer = self.get_offer(offer_id)
        if not job_offer:
            return  # L'offre n'existe pas

        missing_questions_data = job_offer.get("missing_question")
        if not missing_questions_data:
            return  # Aucune question à retirer

        # Transformer en liste et supprimer la question si présente
        missing_questions = [
            q.strip() for q in missing_questions_data.split(";") if q.strip() and q.strip() != question_key
        ]

        # Met à jour le champ : None s’il n’y a plus de questions
        new_value = ";".join(missing_questions) if missing_questions else None
        self.update_offer_missing_questions(offer_id, new_value)
