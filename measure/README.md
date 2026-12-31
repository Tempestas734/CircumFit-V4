Cette API calcule la circonférence de la taille et l'indice de rondeur corporelle (BRI) à partir de deux images (vue frontale et vue latérale) et de la taille de l'utilisateur. Elle est déployée sur un serveur accessible publiquement.

Pour calculer le BRI, `/calculate-bri` reçoit les photos ainsi que les champs
`patient_id` (pseudonyme accepté), `sex` (`Male` ou `Female`), `age`,
`weight_kg` et `user_height_cm` (de 100 à 230 cm). L'identifiant, le sexe,
l'âge et le poids sont transmis et validés, mais ne sont ni enregistrés ni
utilisés dans la formule actuelle du BRI.

L'API est déployée sur : https://circumfit-v4.onrender.com
endpoint (/calculate-bri) : https://circumfit-v4.onrender.com/calculate-bri

### Collecte locale des séances de calibration

L'API peut enregistrer localement les mesures de calibration dans
`measure/sessions.db` (SQLite, créé automatiquement au démarrage). Elle ne
stocke ni nom, ni adresse e-mail, ni identité. Le `client_uuid` est un
identifiant technique généré par le client et sert uniquement à éviter les
doublons de séance.

#### Utilisation simple sous Windows

Pour distribuer un lanceur Windows sans demander aux utilisateurs d'installer
Python ou d'utiliser le terminal, créer `dist/CircumFitCollector.exe` depuis
un PC Windows avec Python 3.11 installé :

```powershell
powershell -ExecutionPolicy Bypass -File measure\build_windows_launcher.ps1
```

Partager `dist/CircumFitCollector.exe` via Google Drive. L'utilisateur
double-clique sur le fichier ; le site s'ouvre sur le PC. Si Windows affiche
une alerte de pare-feu, autoriser l'accès uniquement sur les réseaux privés.
Le PC et le téléphone doivent être sur le même Wi-Fi. Dans l'app Android,
ouvrir **Réglages de collecte**, saisir l'adresse affichée par le lanceur,
tester la connexion et l'enregistrer. L'adresse doit être reconfigurée si le
réseau ou l'adresse IP du PC change.

Le lanceur conserve les séances dans
`%LOCALAPPDATA%\CircumFit\sessions.db`. Fermer sa fenêtre arrête le serveur ;
les séances déjà enregistrées restent sur le PC. Le serveur local n'est pas
protégé par authentification : ne pas autoriser les réseaux publics et ne pas
exposer le port 5000 à Internet.

Pour lancer l'API sur l'ordinateur qui héberge la base, depuis la racine du
dépôt :

```powershell
python -m pip install -r measure\requirements.txt
python -m measure.app
```

Le serveur écoute sur `0.0.0.0` et le port `5000` par défaut (ou la variable
d'environnement `PORT`). Depuis un autre appareil du même réseau privé,
utiliser `http://<IP_LOCALE_DU_SERVEUR>:5000`. La base SQLite est un fichier
local : lancer plusieurs instances de l'API sur des machines différentes ne
partage pas les données.

Les routes de collecte ne sont pas authentifiées. Ne pas les déployer sur
l'instance publique Render ni les exposer à Internet sans ajouter au préalable
un contrôle d'accès et un stockage persistant adapté.

Routes de collecte :

- `GET /health` : vérifie que l'API répond.
- `GET /collect` : ouvre la page de saisie en français. Elle actualise les
  séances toutes les deux secondes, confirme la saisie de la mesure réelle et
  permet le téléchargement du CSV.
- `POST /sessions` : crée une séance en JSON avec `client_uuid`,
  `front_width_app_cm`, `side_depth_app_cm` et `waist_app_cm`. Champs
  facultatifs : `bri_app`, `height_cm`, `app_version`,
  `distance_between_marks_cm`, `front_manual_guidance` et
  `side_manual_guidance`. La distance est comprise entre 50 et 1000 cm.
  Les deux indicateurs précisent si le cadrage correspondant a été confirmé
  manuellement. Une répétition du même `client_uuid` renvoie la séance déjà
  enregistrée avec le statut 200.
- `GET /sessions` : liste les séances, de la plus récente à la plus ancienne.
- `POST /sessions/<id>/reference` : ajoute une seule fois
  `{"waist_reference_cm": 95.2}`. La valeur doit être comprise entre 40 et
  250 cm. Une deuxième tentative renvoie 409 ; une valeur hors limites renvoie
  400.
- `GET /export.csv` : télécharge uniquement les séances avec une mesure réelle.

Le CSV est séparé par des virgules, utilise le point comme séparateur décimal,
et contient les colonnes dans cet ordre :

```text
sample_id,front_width_app_cm,side_depth_app_cm,waist_reference_cm,waist_app_cm,bri_app,height_cm,app_version,distance_between_marks_cm,front_manual_guidance,side_manual_guidance,created_at
```

Pour autoriser l'accès depuis le réseau local sous Windows, ouvrir PowerShell
en administrateur et créer une règle entrante limitée au sous-réseau local et
aux réseaux privés :

```powershell
New-NetFirewallRule -DisplayName "CircumFit API TCP 5000" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 5000 -RemoteAddress LocalSubnet -Profile Private
```

Ne pas exposer ce port sur un réseau public. Le port 5000 peut être remplacé en
définissant `PORT`, auquel cas la règle du pare-feu doit être adaptée.
 
Erreur 405 - Method Not Allowed :

    Vérifiez que vous utilisez bien une requête POST au lieu de GET.

Erreur 404 - Not Found :

    Vérifiez l'URL de l'endpoint.
    Assurez-vous que le serveur est actif.

Le fichier app.py est l'API utilisé pour l'application (relié à l'interface et déploier en ligne).

Le fichier measure_final.py est pour tester et améliorer l'algorithme de mesure individuellement. C'est un fichier python indépendant que vous pouvez runner en indiquant les chemins des photos et en changeant la taille du sujet. Les modifications finales devront esnuite être ajoutées sur app.py.

Les fichiers requirements.txt et Procfile sont utilisés pour le déploiement en ligne de l'algorithme (cf rapport).

### Circonférence elliptique et facteur de forme

Les fonctions de mesure renvoient des **largeurs complètes** en centimètres :
`largeur_taille_cm` correspond à la largeur frontale et `profondeur_taille_cm`
à la profondeur latérale. Ce ne sont pas des demi-axes.

Le calcul utilise les demi-axes `r₁ = largeur_taille_cm / 2` et
`r₂ = profondeur_taille_cm / 2`, puis l'approximation de Ramanujan :

`π × [3(r₁ + r₂) − √((3r₁ + r₂)(r₁ + 3r₂))]`

Le BRI suit l'équation de Thomas et al. :

`BRI = 364,2 − 365,5 × √(1 − (circonférence / (π × taille))²)`

Le résultat est multiplié par un facteur de forme. Il vaut actuellement **1,0
(non calibré)**, car aucun jeu de mesures de référence au mètre ruban n'est
disponible dans le dépôt. La fonction `calibrate_waist_shape_factor` de
`circumference.py` permet de l'ajuster par moindres carrés à partir de mesures
frontales, latérales et de circonférences de référence ; la valeur retournée
doit ensuite remplacer `DEFAULT_WAIST_SHAPE_FACTOR`. Tant que ce facteur n'a
pas été calculé sur des données de référence, les résultats ne doivent pas être
présentés comme calibrés.

Après avoir téléchargé `circumfit_calibration.csv` depuis `/collect`, proposer
un facteur et comparer les erreurs avant/après calibration avec :

```powershell
python measure\calibrate_from_csv.py circumfit_calibration.csv
```

Le script signale les jeux de moins de cinq séances et n'applique pas
automatiquement le facteur au serveur.

### Segmentation et mesure multi-lignes (A-04, F-23)

Les bords de la silhouette sur la ligne de mesure sont trouvés en priorité
avec le **masque de segmentation** de MediaPipe Pose (`enable_segmentation=True`,
modèle déjà embarqué, aucune dépendance ajoutée). La largeur retenue est celle
du segment « personne » qui contient le milieu des hanches : les bras écartés,
les motifs des vêtements, les ombres et le décor ne coupent plus la mesure.

**Canny reste en repli** si le masque est absent, quasi vide, couvre presque
toute l'image, ou si le segment obtenu touche le bord de l'image ou a une
largeur aberrante. Si aucune méthode n'aboutit, la mesure renvoie `None`
(au lieu d'une largeur égale à toute l'image comme en V2).

Pour chaque vue, la largeur est mesurée sur neuf lignes autour du niveau choisi
(bande de ±2 % de la hauteur détectée) ; la médiane des lignes valides est
utilisée. Les détails de méthode et l'écart de largeur sont renvoyés pour
contrôle.

L'API renvoie la méthode utilisée pour chaque vue :

```json
"segmentation": {
  "face":   {"methode": "masque", "raison_repli": null},
  "profil": {"methode": "canny",  "raison_repli": "masque absent"}
}
```

Le code est dans `segmentation.py` (fonctions pures). Tests :
`python -m pytest measure -q` depuis la racine du dépôt.

Limite connue : si les bras touchent le tronc au niveau de la ligne de mesure,
le masque les inclut. Le protocole de pose (F-10) et le contrôle qualité (F-14)
doivent l'éviter.
