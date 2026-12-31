# SmartMed — Frontend (Flutter)

Application mobile de gestion intelligente des rendez-vous médicaux
et du temps d'attente.

## Démonstration sur Chrome

Démarrer le [backend SmartMed](https://github.com/jridi-molka/SmartMed-Backend#démarrage-docker-local-us35) et charger les données fictives avant la première connexion. Vérifier que [Swagger](http://localhost:8000/docs) répond. Installer Git, Flutter avec le support Web et Chrome. La recette a utilisé Flutter 3.47.6.

Depuis le dossier qui accueillera le dépôt, dans PowerShell :

```powershell
git clone https://github.com/jridi-molka/SmartMed-front.git
Set-Location SmartMed-front/frontend
flutter doctor
flutter pub get
flutter run -d chrome --web-port 53923
```

Pour un dépôt déjà cloné, partir directement de son dossier `frontend`. Garder le terminal ouvert. Si le port est occupé, vérifier si [SmartMed est déjà lancé](http://localhost:53923/) avant de relancer Flutter.

Le client actuel utilise `http://localhost:8000` dans `lib/core/constants/api_constants.dart`. Le port 18081 de la recette Docker séparée sert au contrôle de l’API. Le paramètre Dart `API_URL` ne change pas cette adresse. Pour la démo, utiliser le port 8000 et une seule instance de l’API.

## Comptes de démonstration

Ouvrir le même lien dans deux profils de navigateur, par exemple Chrome et Edge. Utiliser les mots de passe définis au chargement de la base. Les adresses suivantes sont des identifiants de démonstration, sans envoi de courriel.

| Rôle | Identifiant après initialisation | Variable de mot de passe |
|---|---|---|
| Patient | `patient2@gmail.com` à `patient6@gmail.com` | `SEED_PATIENT_PASSWORD` |
| Médecin | `doctor1@smartmed-demo.com` | `SEED_DOCTOR_PASSWORD` |
| Administration | Adresse choisie dans `ADMIN_EMAIL` | `ADMIN_PASSWORD` |

### Réserver et suivre un rendez-vous

1. **Patient** — Ouvrir « Trouver un médecin », rechercher par nom, spécialité ou ville. Réinitialiser les filtres si la liste est vide. En cas de refus du GPS, la position approximative correspond à Tunis.
2. **Patient** — Ouvrir la fiche du médecin connecté dans le second navigateur. Réserver un créneau disponible du jour puis signaler son arrivée. Si le cabinet est fermé, choisir une plage ouverte depuis le compte médecin.
3. **Médecin** — Dans la file, appeler le suivant, commencer puis terminer la consultation. Le patient retrouve les alertes dans la cloche. Le temps indiqué dans un message correspond à l’heure d’envoi. La file actualisée fournit la dernière estimation.
4. **Patient** — Après la consultation, déposer une note et un avis. **Admin** — Consulter les avis, tester un masquage motivé puis restaurer l’avis. Vérifier les statistiques sur 7 ou 30 jours.

| Recherche et filtres | Sélection du créneau |
|---|---|
| ![Liste des médecins fictifs](docs/images/recherche.png) | ![Créneaux disponibles](docs/images/creneaux.png) |
| **File du médecin** | **Statistiques de l’administration** |
| ![File de démonstration](docs/images/file.png) | ![Tableau de bord](docs/images/statistiques.png) |

Les captures proviennent de la base de recette. Les dates et les compteurs dépendent du jour et des opérations déjà réalisées.

### Notifications Web

Autoriser les notifications sur `http://localhost:53923` puis réduire la fenêtre sans fermer le navigateur. Pour un autre projet Firebase, adapter la configuration Web publique et la clé VAPID publique dans `frontend/web/firebase-config.js`, puis configurer le serveur du même projet. Le JSON privé du compte de service reste en dehors des deux dépôts. Sans envoi push, consulter les notifications dans l’application.

## Structure de `lib/`

| Dossier | Rôle |
|---|---|
| `core/constants/` | adresse et routes de l'API |
| `core/network/` | client HTTP, gestion des erreurs |
| `core/storage/` | stockage sécurisé du token |
| `models/` | classes de données (User, LoginResponse...) |
| `services/` | appels à l'API (AuthService...) |
| `screens/` | écrans de l'application |
| `widgets/` | composants réutilisables |
| `routes/` | navigation |

## Contrat API

La source de vérité est le Swagger du Backend :
`http://localhost:8000/docs`.
Si un endpoint ou un champ change, le développeur concerné prévient
l'autre avant de merger.

## Règles Git

- Ne jamais développer sur `main`.
- Une branche par fonctionnalité : `feature/flutter-...`
- Une Pull Request limitée à une fonctionnalité, testée.
- Ne jamais commiter de token, mot de passe ou fichier `.env`.

## Tests

```bash
flutter analyze
flutter test
```