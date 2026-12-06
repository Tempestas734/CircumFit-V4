# Pilote de collecte CircumFit

## Mise en route

- [ ] Connecter le PC et le téléphone au même réseau local (même Wi-Fi ou
  réseau privé).
- [ ] Sur le PC, exécuter `ipconfig` et relever son adresse IPv4 sur
  l'interface Wi-Fi/Ethernet active, par exemple `192.168.1.20`.
- [ ] Depuis la racine du dépôt, démarrer l'API :
  `python -m measure.app` (port par défaut : `5000`).
- [ ] Si nécessaire, autoriser le port TCP 5000 sur le profil réseau privé
  Windows, limité au sous-réseau local :

  ```powershell
  New-NetFirewallRule -DisplayName "CircumFit API TCP 5000" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 5000 -RemoteAddress LocalSubnet -Profile Private
  ```

- [ ] Depuis le navigateur du PC, vérifier `http://127.0.0.1:5000/health`,
  puis ouvrir `http://127.0.0.1:5000/collect`.
- [ ] Dans l'application du téléphone, ouvrir **Réglages** et saisir
  `http://<IPv4_DU_PC>:5000`, par exemple `http://192.168.1.20:5000`.
- [ ] Appuyer sur **Tester la connexion**, puis enregistrer l'adresse.
- [ ] Effectuer une mesure d'essai et vérifier que son identifiant apparaît
  dans la page `/collect`. Ne pas exposer l'API au réseau public.

## Protocole de mesure au ruban

1. Utiliser le même ruban et la même personne qui effectue toutes les lectures.
   Associer chaque lecture à `sample_id` uniquement ; ne pas inscrire de nom.
2. Définir à l'avance le niveau anatomique de référence et le garder identique
   pour chaque personne et chaque lecture. Le ruban doit correspondre au niveau
   de taille visé par la mesure photo ; ne pas alterner entre le nombril et la
   taille naturelle.
3. Demander à la personne de se tenir debout, droite, pieds dans la position
   indiquée par le protocole photo, abdomen relâché et bras écartés du tronc.
4. Placer le ruban autour de la taille, horizontal et parallèle au sol. Le
   ruban doit être ajusté sans comprimer la peau.
5. Lire le tour à la fin d'une expiration normale, sans demander de rentrer ou
   de gonfler le ventre. Noter la valeur en centimètres avec une précision
   constante (par exemple au millimètre).
6. Prendre la mesure réelle au même niveau après la séance photo, sans changer
   la posture. Garder la même distance, hauteur et orientation du téléphone
   pour les photos de face et de profil.
7. Saisir la valeur sur la ligne correspondante de `/collect` et vérifier le
   `sample_id` avant de confirmer : une référence enregistrée ne peut pas être
   modifiée. Si la lecture semble douteuse, la reprendre avant validation.

## Phases du pilote

### Phase 1 — 5 personnes

- Collecter cinq séances complètes pour vérifier le réseau, l'appariement des
  résultats, la mesure au ruban et le CSV.
- Contrôler que chaque séance n'apparaît qu'une fois et que les unités sont en
  centimètres.
- Exporter `circumfit_calibration.csv` et exécuter depuis la racine :
  `python measure/calibrate_from_csv.py circumfit_calibration.csv`.
- Le script affiche un avertissement sous cinq séances ; avec cinq, le facteur
  reste exploratoire et ne doit pas être considéré comme une validation.

### Phase 2 — 30 personnes

- Collecter trente séances en gardant exactement le même protocole et en
  couvrant des tailles et morphologies variées.
- Vérifier les lignes manquantes, les valeurs aberrantes et les écarts entre
  répétitions avant d'interpréter le facteur.
- Pour évaluer la généralisation, réserver des séances de validation avant de
  calculer le facteur (par exemple 20 pour le calcul et 10 pour le contrôle).
  Ne pas évaluer la précision uniquement sur les mêmes séances qui ont servi
  à ajuster le facteur.
- Conserver le CSV brut exporté et le rapport du script comme artefacts du
  pilote. Ne remplacer la constante de production qu'après revue des résultats.
