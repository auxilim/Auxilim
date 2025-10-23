from functools import wraps
from playwright.async_api import TimeoutError as PlaywrightTimeoutError

from node.tools.json_registry import JsonRegistry


class ElementNotFoundError(Exception):
    registry = JsonRegistry()

    def __init__(self, workflow: str, job_board: str, element: str):
        super().__init__(f"Failed to {workflow} on job board '{job_board}' on this element: {element}")
        self.registry.set_element_registry()


class Error(Exception):

    def safe_web_action(self, action_name):
        def decorator(func):
            @wraps(func)
            async def wrapper(self, selector: str, *args, parent_selector: str = None, **kwargs):
                try:
                    return await func(self, selector, *args, parent_selector=parent_selector, **kwargs)
                except PlaywrightTimeoutError:
                    raise ElementNotFoundError(selector, action_name, parent_selector)

            return wrapper

        return decorator