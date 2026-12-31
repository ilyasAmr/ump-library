# UMP Library

**Une bibliothèque sans murs.** Application Android en français pour lire, réviser et travailler en petit groupe. *A place to learn, a world to escape, a space to belong.*

Lire hors connexion, préparer un examen et partager un tableau en direct dans la même application. Le mode local reste autonome. Le mode en ligne utilise exclusivement le projet Firebase **ump-library-1a356** sur Spark, sans compte de facturation.

## Aperçu

| Accueil | Explorer | Lecture |
| --- | --- | --- |
| ![Accueil](docs/accueil.png) | ![Catalogue](docs/explorer.png) | ![Lecture](docs/lecture.png) |

[Création de compte](docs/connexion.png) · [Salons](docs/salons.png)

Captures du rendu Flutter de cette application en test de widgets (390 × 844 points, profil de démonstration). Les polices et la barre système peuvent varier sur un téléphone.

## Réviser sans connexion

1. Dans le lecteur, appuyer longuement sur le texte, ajuster la sélection puis choisir **Surligner**. Les passages qui se chevauchent fusionnent.
2. Dans **Ma bibliothèque → Carnet personnel**, relire le chapitre ou choisir **Créer une fiche**. Saisir la question. Le passage devient la réponse et le titre du livre donne son nom au paquet.
3. Ouvrir **Fiches mémoire**, choisir **Tout réviser**, puis révéler chaque réponse et s’autoévaluer. **Reprendre les erreurs** redonne seulement les questions manquées. La progression reste sur l’appareil après fermeture.

## Parcours

- **Accueil** — reprendre une lecture, suivre les objectifs de la journée, démarrer un minuteur ou déballer un livre mystère.
- **Explorer** — 13 fiches pédagogiques avec exemples et exercices et 13 textes littéraires originaux. Recherche dans les titres, signatures, thèmes et chapitres. Filtres cumulables, tri et assistant de sélection via les étincelles.
- **Lecture** — sommaire, thème nuit, jour ou sépia, taille, mode sans commandes, signets par chapitre, notes et reprise. La progression utilise le chapitre et la position relative de défilement. Le dernier bouton confirme la fin.
- **Salons** — neuf types, visibilité, capacité de 2 à 12 personnes, discussion, partage de fiches, appel externe, tableau et focus de groupe. Les membres affichés sont des connexions au salon.
- **Ma bibliothèque** — historique, favoris, listes de découverte et révision, collections nommées, notes modifiables et avis privés sur les fiches.
- **Profil** — emblème, filière, préférences, statistiques, distinctions, objectifs, minuteur avec pauses, fiches mémoire et planning de révision. Le nouveau planning remplace le précédent.

Les recommandations sont calculées sur l’appareil. Le classement ajoute 30 points pour le genre, 25 par thème demandé, 20 pour l’ambiance, 15 pour l’objectif et 10 pour une ambiance déjà lue. Un livre terminé perd 50 points. Les durées sont des estimations de lecture hors exercices.

## Installation et compilation

Environnement utilisé : Flutter stable 3.47.7, Dart 3.13.5, Android SDK 36. Utiliser un JDK compatible avec Gradle, configurer Android Studio et accepter les licences Android. Sur Windows, activer la prise en charge des liens symboliques si Flutter le demande. Le projet désactive la compilation incrémentale Kotlin pour les caches sur des lecteurs différents.

```sh
git clone https://github.com/ilyasAmr/ump-library.git
cd ump-library
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <identifiant-android>
flutter build apk --release
```

Android 7.0 (API 24) minimum. Les architectures ARM 32 bits, ARM 64 bits et x86_64 sont incluses.

Sortie **build/app/outputs/flutter-apk/app-release.apk**. Installer le fichier sur un téléphone compatible ou utiliser `adb install -r build/app/outputs/flutter-apk/app-release.apk` avec un appareil de test autorisé. La signature de démonstration utilise la clé de débogage locale. Avant une publication en boutique, choisir un identifiant définitif et une clé de distribution privée. Aucun binaire ni secret de signature dans Git.

À l’ouverture, choisir **En ligne** pour Firebase ou **Local** pour un compte sur ce téléphone. Si une ancienne session locale est ouverte, passer par **Profil → Se déconnecter**. Créer le compte en ligne séparément. Réutiliser la même adresse ne transfère ni le mot de passe ni les notes locales.

## Démonstration en cinq minutes

1. **0:00–0:45** — ouvrir le profil préparé, présenter les intérêts et passer du thème nuit au thème clair.
2. **0:45–1:45** — chercher « royaume », ajouter aux favoris, ouvrir le deuxième chapitre, poser un signet et retrouver la progression dans la bibliothèque.
3. **1:45–2:20** — montrer l’assistant de découverte, puis révéler un livre mystère.
4. **2:20–4:20** — sur deux téléphones avec deux comptes en ligne distincts, créer un salon **Internet**. Les téléphones peuvent être sur deux réseaux différents. Sur le premier, ouvrir **Groupe → Copier le code**, transmettre le code en privé et le coller sur le second via **Rejoindre avec un code**. Envoyer une fiche, tracer deux couleurs, annuler son propre trait et démarrer le focus partagé. Montrer le dialogue Jitsi.
5. **4:20–5:00** — revenir au profil, ouvrir les fiches mémoire puis conclure sur les données conservées hors connexion.

Préparer les comptes et tester le réseau avant la séance. Sans second appareil, montrer le tableau local et préciser que la démonstration est individuelle.

## Salons Wi-Fi locaux

- Les appareils doivent pouvoir communiquer en IPv4. Utiliser un réseau privé de confiance sans isolation des clients. Les annonces publiques passent par UDP 43917. Une invitation directe contourne uniquement l’absence d’annonces, pas un blocage des connexions TCP. Sans adresse locale, le salon est limité à l’appareil.
- Le code contient l’adresse, le port et une clé aléatoire. Toute personne ayant ce code peut entrer dans la limite de capacité. Les salons publics diffusent ces informations sur le réseau. Les salons privés ne les annoncent pas. Les pseudonymes ne prouvent pas une identité universitaire.
- Les trames utilisent AES-GCM, un défi de connexion et un compteur directionnel. L’hôte ordonne les événements, limite les places et contrôle l’effacement, l’exclusion et le minuteur. Une exclusion déconnecte sans bannissement permanent. Fermer et recréer le salon si le code a circulé.
- Les 100 derniers messages et 180 derniers traits sont conservés en mémoire. Les coordonnées sont normalisées. L’annulation cible ses propres traits. Le focus de groupe utilise une échéance commune et suppose des horloges réglées.
- Garder l’application hôte active. Le retour arrière de l’hôte ferme le salon. Android peut suspendre la connexion en arrière-plan. Après une coupure, rejoindre de nouveau si le salon existe toujours.
- L’icône vidéo ouvre un lien HTTPS distinct par salon sur [Jitsi Meet](https://meet.jit.si/). Internet requis. Le créateur peut devoir [se connecter](https://jitsi.org/blog/authentication-on-meet-jit-si/). Le navigateur ou l’application externe gère les autorisations, le son et la vidéo. Le partage d’écran dépend du client. Le lien de réunion a une durée de vie indépendante du salon. Aucune garantie de disponibilité du service public.

## Architecture et données

| Fichier | Responsabilité |
| --- | --- |
| lib/main.dart, lib/design.dart | démarrage, authentification, préférences, navigation, thème et illustrations |
| lib/store.dart | modèle Book, état ChangeNotifier, authentification locale, classement, persistance |
| lib/library.dart, lib/reader.dart | catalogue, bibliothèque, découverte et lecture |
| lib/cloud.dart, lib/cloud_room.dart | compte Firebase, copie Firestore et salons sur Internet |
| lib/network.dart | découverte UDP, hôte TCP, invitations et diffusion |
| lib/rooms.dart | conversation, tableau CustomPainter, participants et accès Jitsi |
| lib/tools.dart | profil, suivi du temps, examens et fiches |
| assets/books.json | identifiants stables, métadonnées et chapitres embarqués |

Les identifiants numériques correspondent à la position des livres dans le fichier. Ajouter les nouveaux livres à la fin. SharedPreferences conserve la session active, un sel et un vérificateur PBKDF2-HMAC-SHA256 par compte, puis un document JSON par profil. Celui-ci regroupe favoris, historique, positions, signets, collections, notes, avis, objectifs, séances, fiches et planning. Les distinctions sont calculées à partir des activités. Le temps de lecture mesure la visibilité du lecteur par intervalles de cinq secondes, pas l’attention réelle.

Les données personnelles locales ne sont pas chiffrées par l’application. Ne pas utiliser ce prototype pour des informations sensibles. Pour un compte local, il n’y a ni récupération par courriel ni sauvegarde distante. Effacer les données de l’application peut entraîner leur perte.

## Firebase sur Android

Le projet **ump-library-1a356** (340777640835) utilise Firebase Authentication par e-mail et mot de passe, Firestore Standard en mode natif et Realtime Database. Les deux bases sont dans **europe-west1**. Les limites gratuites de [Spark](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans) s’appliquent. Aucun SMS, stockage de fichiers, service facturé ni fonction serveur.

### Utilisation

1. **En ligne** — créer un compte ou se connecter. Pour réinitialiser le mot de passe, saisir son adresse sur l’écran de connexion et choisir **Mot de passe oublié ?**. Le mode local reste indépendant.
2. **Profil → Sauvegarde Firebase** — le premier profil en ligne est envoyé à la création et à la fin du paramétrage. Ensuite, choisir **Sauvegarder** pour remplacer la copie distante par les lectures, les notes et les révisions actuelles. Sur un nouvel appareil, le premier accès récupère cette copie. Sur un appareil déjà utilisé, **Restaurer** remplace le profil local. Il n’y a pas de fusion des modifications concurrentes.
3. **Salons → Créer un salon → Internet** — les salons distants sont privés. Dans **Groupe**, copier le code commençant par UMP- et le communiquer uniquement aux invités. Un autre compte en ligne utilise **Rejoindre avec un code**. Conserver le salon ouvert chez l’hôte. Tester la discussion, le tableau et le compte à rebours. La découverte publique reste locale au Wi-Fi.

### Installation depuis Git

L’APK local est configuré. Pour une nouvelle compilation depuis un clone, télécharger le fichier Android de [l’application enregistrée](https://console.firebase.google.com/project/ump-library-1a356/settings/general) pour `com.example.ump_library` et le placer dans `android/app/google-services.json` avant la compilation. Ce fichier est ignoré par Git. En son absence, l’application reste utilisable localement. Gradle vérifie le projet, son numéro et l’URL de base. Flutter vérifie également l’identifiant de l’application. Aucune clé de compte de service requise.

Pour mettre à jour les règles depuis une session CLI autorisée, sélectionner explicitement le compte dédié avec `--account`. Ne pas modifier le compte global.

```sh
firebase deploy --only firestore:rules,database --project ump-library-1a356 --account "<adresse du compte UMP Library>"
```

### Données et autorisations

- Firestore `users/{uid}` contient une version, une date serveur et le profil au format JSON. Lecture directe et écriture limitées au titulaire. Pas de liste de comptes. Limite applicative de 700 000 octets. Les mots de passe Firebase ne sont pas sauvegardés dans ce document.
- Realtime Database `rooms/{code}` contient le propriétaire, les demandes d’entrée, les membres, les exclusions, l’état du groupe, les commandes des invités et les événements acceptés. Seul l’hôte valide les commandes et publie les événements. Les invités ne peuvent pas se déclarer membres. Le code est une invitation transmissible. Les membres voient les pseudonymes et identifiants de session. Les échanges Firebase ne bénéficient pas du chiffrement applicatif des salons Wi-Fi.
- La diffusion est limitée aux 500 derniers événements. Une arrivée tardive peut donc ne pas reconstituer tout un ancien tableau. La fermeture et la déconnexion de l’hôte déclenchent le nettoyage du salon. Une coupure réseau peut interrompre la session. Jitsi reste externe.
- Ces règles sont un prototype. Avant une diffusion large, revoir les règles, les quotas, les risques de spam, la confidentialité, les sauvegardes et la suppression des comptes. Le client hôte doit rester actif et les comptes ne prouvent pas une affiliation universitaire.

## Tests et attribution

Pour reproduire les captures sur Windows, définir `FLUTTER_ROOT` sur le dossier du SDK Flutter puis lancer `flutter test --dart-define=SHOTS=true test/widget_test.dart --plain-name Accueil`. Le rendu utilise les polices locales Arial et Georgia ainsi que les icônes Material du SDK. Les images seront régénérées dans `docs/`.

Les tests couvrent les comptes, la reprise locale, la navigation, le lecteur, les favoris, les commandes de focus, les messages et le dessin. Des clients TCP distincts communiquent en boucle locale pour vérifier les invitations, les limites, la synchronisation et la modération. Des essais REST sur le projet dédié ont aussi vérifié l’inscription et la connexion de deux comptes temporaires, le refus des accès croisés, la réception d’un événement en direct et le retrait des droits d’un invité. Les comptes et leurs données de test ont été supprimés. Ces essais ne remplacent pas un test de l’APK sur deux téléphones ou un appel réel.

Textes et illustrations créés pour UMP Library avec assistance générative. « Plume UMP » et « Atelier UMP » sont des signatures éditoriales internes. Les couvertures sont dessinées par Flutter. Aucun extrait de livre commercial ni visuel récupéré sur Internet. Flutter, Material Icons, shared_preferences, cryptography et url_launcher conservent leurs licences respectives disponibles dans leurs distributions. Aucune licence de redistribution des contenus originaux n’est accordée ici.
