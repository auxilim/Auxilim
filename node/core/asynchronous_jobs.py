import os
import platform
from datetime import datetime, timedelta

# OS dependant libs
try:
    import win32com.client
except ModuleNotFoundError:
    pass

def manage_scheduled_task(json_registry, default_folder, auxilim_default_executable_name, time_delta, logger):
    # This function will manage the scheduled task according to the user_info.json
    time_delta = int(time_delta)
    if platform.system() == "Windows":
        if json_registry.get_user_info("scheduled_task").get("enabled") == "y" and not check_scheduled_task_node():
            create_windows_scheduled_tasks_node_execution(
                os.path.join(default_folder, auxilim_default_executable_name), default_folder, time_delta)
            logger.debug("Success to create the Windows scheduled task.")
        elif json_registry.get_user_info("scheduled_task").get("enabled") == "y" and check_scheduled_task_node():
            logger.debug("The scheduled task is up and running.")
        elif json_registry.get_user_info("scheduled_task").get("enabled") == "n" and check_scheduled_task_node():
            delete_windows_scheduled_task()
            logger.debug("Success to remove the Windows scheduled task.")
        else:
            pass
    else:
        logger.debug("This plateforme does not have the OS requirement.")


def check_scheduled_task_node() -> bool:
    """
    Vérifie si la tâche planifiée 'Auxilim Node Update' est correctement configurée.
    Retourne un dict avec le résultat de la vérification.
    """
    scheduler = win32com.client.Dispatch('Schedule.Service')
    scheduler.Connect()
    root_folder = scheduler.GetFolder("\\")

    try:
        task = root_folder.GetTask('Auxilim Node Execution')
        if task:
            return True
        else:
            return False
    except Exception:
        return False


def check_scheduled_task_node_update() -> bool:
    """
    Vérifie si la tâche planifiée 'Auxilim Node Update' est correctement configurée.
    Retourne un dict avec le résultat de la vérification.
    """
    scheduler = win32com.client.Dispatch('Schedule.Service')
    scheduler.Connect()
    root_folder = scheduler.GetFolder("\\")

    try:
        task = root_folder.GetTask('Auxilim Node Update')
        if task:
            return True
        else:
            return False
    except Exception:
        return False


def create_windows_scheduled_tasks_node_update(auxilim_default_executable_name, auxilim_default_update_name,
                                               default_folder, client_archive_file, client_folder):
    # This function will create a Windows scheduled task to update Auxilim
    # (delete the old executable and rename the new)

    # Convertir the time delta to int
    scheduler = win32com.client.Dispatch('Schedule.Service')
    scheduler.Connect()
    root_folder = scheduler.GetFolder("\\")
    task_def = scheduler.NewTask(0)

    # Define the first execution 60 minutes after the first execution
    start_time = datetime.now() + timedelta(minutes=30)
    trigger = task_def.Triggers.Create(1)
    trigger.StartBoundary = start_time.isoformat()

    # Create action
    TASK_ACTION_EXEC = 0
    action = task_def.Actions.Create(TASK_ACTION_EXEC)
    action.ID = 'Auxilim Node Update'

    # Utilisation de PowerShell
    action.Path = 'powershell.exe'

    # Construction de la commande PowerShell
    ps_command = f"""
    Move-Item '{default_folder}\\{auxilim_default_update_name}' '{default_folder}\\{auxilim_default_executable_name}' -Force;
    Rename-Item '{default_folder}\\{auxilim_default_update_name}' '{default_folder}\\{auxilim_default_executable_name}' -Force;
    Expand-Archive -LiteralPath "{client_archive_file}" -DestinationPath {client_folder} -Force
    """

    # Compactage sur une seule ligne
    ps_command = ps_command.replace("\n", " ").strip()

    action.Arguments = f"-NoLogo -NoProfile -WindowStyle Hidden -Command \"{ps_command}\""

    # Dossier de travail
    action.WorkingDirectory = default_folder

    # Masquer la fenêtre
    action.HideAppWindow = True

    # Set parameters
    task_def.RegistrationInfo.Description = "Mise à jour d'Auxilim Node"
    task_def.Settings.Enabled = True
    task_def.Settings.StopIfGoingOnBatteries = False

    # Register task
    # If task already exists, it will be updated
    TASK_CREATE_OR_UPDATE = 6
    TASK_LOGON_NONE = 0
    root_folder.RegisterTaskDefinition(
        'Auxilim Node Update',  # Task name
        task_def,
        TASK_CREATE_OR_UPDATE,
        '',  # No user
        '',  # No password
        TASK_LOGON_NONE)


def create_windows_scheduled_tasks_node_execution(executable_location, default_folder, time_delta):
    # Initialize the Task Scheduler COM object
    scheduler = win32com.client.Dispatch('Schedule.Service')
    scheduler.Connect()
    root_folder = scheduler.GetFolder("\\")
    task_def = scheduler.NewTask(0)

    # Set the start time to now + time_delta (in minutes)
    start_time = datetime.now() + timedelta(minutes=time_delta)
    trigger = task_def.Triggers.Create(2)  # 2 = TASK_TRIGGER_TIME
    trigger.StartBoundary = start_time.isoformat()
    trigger.Repetition.Interval = "PT{}M".format(time_delta)  # Repeat every X minutes
    trigger.Repetition.Duration = "P365D"  # During a long period of time

    # Create the task action using PowerShell to run the executable silently
    action = task_def.Actions.Create(0)  # 0 = TASK_ACTION_EXEC
    action.ID = 'Auxilim Node Execution'
    action.Path = "powershell.exe"
    action.Arguments = (
        f'-WindowStyle Hidden -ExecutionPolicy Bypass -Command '
        f'"Start-Process -FilePath \'{executable_location}\' -WindowStyle Hidden"'
    )
    action.WorkingDirectory = default_folder

    # Define task metadata and settings
    task_def.RegistrationInfo.Description = 'Automated job for searching and sending job applications'
    task_def.Settings.Enabled = True
    task_def.Settings.StopIfGoingOnBatteries = False
    task_def.Settings.Hidden = True  # Prevents the task from showing a window or UI

    # Register (or update) the scheduled task
    TASK_CREATE_OR_UPDATE = 6
    TASK_LOGON_NONE = 0
    root_folder.RegisterTaskDefinition(
        'Auxilim Node Execution',
        task_def,
        TASK_CREATE_OR_UPDATE,
        '', '',  # No user or password required
        TASK_LOGON_NONE
    )

def delete_windows_scheduled_task(task_name='Auxilim Node Execution'):
    # This method will remove the scheduled task for Auxilim node execution
    scheduler = win32com.client.Dispatch('Schedule.Service')
    scheduler.Connect()

    # Accès au dossier racine des tâches
    root_folder = scheduler.GetFolder("\\")

    # Vérifie si la tâche existe
    task_names = [task.Name for task in root_folder.GetTasks(1)]
    if task_name not in task_names:
        return

    # Suppression de la tâche par nom
    root_folder.DeleteTask(task_name, 0)
