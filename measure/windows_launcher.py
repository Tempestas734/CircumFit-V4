import os
import socket
import threading
import tkinter as tk
import webbrowser
from pathlib import Path
from tkinter import messagebox


PORT = 5000
COLLECT_URL = f"http://127.0.0.1:{PORT}/collect"


def local_ipv4_address():
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as connection:
            connection.connect(("192.0.2.1", 80))
            return connection.getsockname()[0]
    except OSError:
        return "IP indisponible"


class CircumFitLauncher:
    def __init__(self, root):
        self.root = root
        self.server = None
        self.server_thread = None
        self.phone_url = f"http://{local_ipv4_address()}:{PORT}"

        root.title("CircumFit — Collecte")
        root.geometry("570x300")
        root.resizable(False, False)
        root.protocol("WM_DELETE_WINDOW", self.stop)

        frame = tk.Frame(root, padx=24, pady=20)
        frame.pack(fill="both", expand=True)

        tk.Label(
            frame,
            text="CircumFit — collecte des mesures",
            font=("Segoe UI", 16, "bold"),
        ).pack(anchor="w")
        self.status = tk.StringVar(value="Démarrage du serveur…")
        tk.Label(frame, textvariable=self.status, pady=12).pack(anchor="w")

        tk.Label(
            frame,
            text=(
                "Sur le téléphone, dans Réglages de collecte, saisissez cette "
                "adresse :"
            ),
            wraplength=520,
            justify="left",
        ).pack(anchor="w")
        tk.Label(
            frame,
            text=self.phone_url,
            font=("Consolas", 13, "bold"),
            pady=6,
        ).pack(anchor="w")

        buttons = tk.Frame(frame, pady=10)
        buttons.pack(anchor="w")
        self.open_button = tk.Button(
            buttons,
            text="Ouvrir le site sur ce PC",
            command=self.open_website,
            state="disabled",
        )
        self.open_button.pack(side="left", padx=(0, 8))
        self.copy_button = tk.Button(
            buttons,
            text="Copier l’adresse",
            command=self.copy_phone_url,
        )
        self.copy_button.pack(side="left")

        tk.Label(
            frame,
            text=(
                "Le PC et le téléphone doivent être sur le même Wi-Fi. "
                "Si Windows demande l’accès réseau, autorisez-le sur les "
                "réseaux privés. Fermez cette fenêtre pour arrêter le serveur."
            ),
            wraplength=520,
            justify="left",
            fg="#555555",
        ).pack(anchor="w", pady=(8, 0))

        threading.Thread(target=self.start_server, daemon=True).start()

    def start_server(self):
        try:
            data_directory = Path(
                os.environ.get("LOCALAPPDATA", Path.home() / "AppData" / "Local")
            ) / "CircumFit"
            data_directory.mkdir(parents=True, exist_ok=True)
            os.environ["CIRCUMFIT_DATA_DIR"] = str(data_directory)

            from measure.app import app
            from werkzeug.serving import make_server

            self.server = make_server("0.0.0.0", PORT, app, threaded=True)
            self.server_thread = threading.Thread(
                target=self.server.serve_forever,
                daemon=True,
            )
            self.server_thread.start()
        except Exception as error:
            self.root.after(0, self.show_startup_error, str(error))
            return

        self.root.after(0, self.server_started)

    def server_started(self):
        self.status.set("Serveur actif. Le site de collecte va s’ouvrir.")
        self.open_button.config(state="normal")
        if not webbrowser.open(COLLECT_URL):
            self.status.set(
                "Serveur actif. Cliquez sur « Ouvrir le site sur ce PC »."
            )

    def show_startup_error(self, error):
        self.status.set("Le serveur n’a pas pu démarrer.")
        messagebox.showerror(
            "CircumFit — démarrage impossible",
            "Le serveur local n’a pas pu démarrer.\n\n"
            "Vérifiez que le port 5000 n’est pas déjà utilisé, puis "
            f"relancez l’application.\n\nDétail : {error}",
            parent=self.root,
        )

    def open_website(self):
        if not webbrowser.open(COLLECT_URL):
            messagebox.showerror(
                "Navigateur indisponible",
                f"Ouvrez cette adresse dans votre navigateur :\n{COLLECT_URL}",
                parent=self.root,
            )

    def copy_phone_url(self):
        self.root.clipboard_clear()
        self.root.clipboard_append(self.phone_url)
        self.status.set("Adresse copiée. Collez-la dans les réglages de l’app.")

    def stop(self):
        if self.server is not None:
            self.server.shutdown()
            self.server.server_close()
        self.root.destroy()


def main():
    root = tk.Tk()
    CircumFitLauncher(root)
    root.mainloop()


if __name__ == "__main__":
    main()
