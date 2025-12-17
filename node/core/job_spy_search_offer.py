import json

from jobspy import scrape_jobs

from node.tools.tools import extract_job_id


class JobSpySearchOffer:
    # This class contain every module to handle the jobspy search
    # Project here: https://github.com/cullenwatson/JobSpy

    def __init__(self, logger, search_profile=None, title=None, location=None, radius=None):
        self.logger = logger
        self.search_profile = search_profile
        self.title = title
        self.location = location
        self.radius = radius

    def format(self, jobs):
        final_job_list = []
        raw_job_list = jobs.to_dict()

        if not raw_job_list:
            return final_job_list

        for idx in raw_job_list.get("job_url", {}):
            job_id = extract_job_id(raw_job_list["job_url"].get(idx))
            title = raw_job_list["title"].get(idx)
            company = raw_job_list["company"].get(idx)
            location = raw_job_list["location"].get(idx)

            if job_id:
                job = {
                    "id": job_id,
                    "title": title,
                    "company": company,
                    "location": location
                }
                final_job_list.append(job)

        return final_job_list

    def job_spy_search_offer(self, job_board):
        if self.search_profile is not None:
            jobs = scrape_jobs(
                site_name=[job_board],
                search_term=self.search_profile.get('title'),
                location=self.search_profile.get('location'),
                distance=int(json.loads(self.search_profile.get('radius'))),
                is_remote=False,
                easy_apply=True,
                results_wanted=100,
                country_indeed='france',
            )
        else:
            jobs = scrape_jobs(
                site_name=[job_board],
                search_term=self.title,
                location=self.location,
                distance=int(json.loads(self.radius)),
                is_remote=False,
                easy_apply=True,
                results_wanted=100,
                country_indeed='france',
            )
        return self.format(jobs)