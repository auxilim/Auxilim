import json

from jobspy import scrape_jobs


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
        index = 0
        raw_job_list = jobs.to_dict()
        final_job_list = []
        if  raw_job_list:
            for key in raw_job_list.get("id").items():
                if id is not None:
                    job = {
                        "id": key[1][3:]
                    }
                    final_job_list.append(job)
                index = index + 1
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
                hours_old=72,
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
                hours_old=72,
                country_indeed='france',
            )
        return self.format(jobs)