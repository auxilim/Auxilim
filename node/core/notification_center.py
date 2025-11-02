from plyer import notification

def show_indeed_otp_notifier():
    notification.notify(
        title="Alerte Identification Auxilim",
        message="Un code unique vous a été envoyé par mail pour l'identification Indeed. Renseignez le au plus vite dans l'application Auxilim.",
        timeout=20  # durée en secondes
    )

def show_linkedin_otp_notifier():
    notification.notify(
        title="Alerte Identification Auxilim",
        message="Un code unique vous a été envoyé par mail pour l'identification Linkedin. Renseignez le au plus vite dans l'application Auxilim.",
        timeout=20  # durée en secondes
    )
