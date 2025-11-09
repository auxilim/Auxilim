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
            id TEXT PRIMARY KEY,
            title TEXT,
            location TEXT,
            description TEXT,
            company TEXT,
            job_board TEXT,
            status TEXT,
            contract TEXT
        )
        """
        self.conn.execute(query)
        self.conn.commit()

    def add_offer(self, job_offer: Dict[str, Any]):
        """Insert a new job offer (or replace if id already exists)"""
        query = """
        INSERT OR REPLACE INTO job_offer (
            id, title, location, job_board, status
        ) VALUES (?, ?, ?, ?, ?)
        """
        self.conn.execute(query, (
            job_offer.get("id"),
            job_offer.get("title"),
            job_offer.get("location"),
            job_offer.get("job_board"),
            job_offer.get("status"),
        ))
        self.conn.commit()

    def get_offer(self, offer_id: str) -> Optional[Dict[str, Any]]:
        """Retrieve a job offer by its id"""
        cursor = self.conn.execute("SELECT * FROM job_offer WHERE id = ?", (offer_id,))
        row = cursor.fetchone()
        if row:
            return dict(zip([col[0] for col in cursor.description], row))
        return None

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
