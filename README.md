# UMP Library

**Une bibliothèque sans murs.** Application Android en français pour lire, réviser et travailler en petit groupe. *A place to learn, a world to escape, a space to belong.*

Une étudiante peut commencer un cours sans réseau, noter une question puis partager le même texte avec son groupe sur le Wi-Fi de la faculté. Les comptes et les lectures restent sur le téléphone. Pour collaborer, un téléphone héberge un salon temporaire. Aucun abonnement, serveur payant ou compte cloud n’est nécessaire.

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

À la première ouverture, créer un compte sur cet appareil avec un pseudonyme, une adresse et un mot de passe distinct de ceux des services universitaires. Aucune vérification par courriel. Attendre la fin du calcul du vérificateur puis choisir ses préférences. Réutiliser le même téléphone pour retrouver ses lectures.

## Démonstration en cinq minutes

1. **0:00–0:45** — ouvrir le profil préparé, présenter les intérêts et passer du thème nuit au thème clair.
2. **0:45–1:45** — chercher « royaume », ajouter aux favoris, ouvrir le deuxième chapitre, poser un signet et retrouver la progression dans la bibliothèque.
3. **1:45–2:20** — montrer l’assistant de découverte, puis révéler un livre mystère.
4. **2:20–4:20** — sur deux téléphones du même Wi-Fi, créer un salon privé. Sur le premier, ouvrir **Groupe → Copier le code**, transmettre le code en privé et le coller sur le second via **Rejoindre avec un code**. Envoyer une fiche, tracer deux couleurs, annuler son propre trait et démarrer le focus partagé. Montrer le dialogue Jitsi.
5. **4:20–5:00** — revenir au profil, ouvrir les fiches mémoire puis conclure sur les données conservées hors connexion.

Préparer les comptes et tester le réseau avant la séance. Sans second appareil, montrer le tableau local et préciser que la démonstration est individuelle.

## Fonctionnement des salons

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
| lib/network.dart | découverte UDP, hôte TCP, invitations et diffusion |
| lib/rooms.dart | conversation, tableau CustomPainter, participants et accès Jitsi |
| lib/tools.dart | profil, suivi du temps, examens et fiches |
| assets/books.json | identifiants stables, métadonnées et chapitres embarqués |

Les identifiants numériques correspondent à la position des livres dans le fichier. Ajouter les nouveaux livres à la fin. SharedPreferences conserve la session active, un sel et un vérificateur PBKDF2-HMAC-SHA256 par compte, puis un document JSON par profil. Celui-ci regroupe favoris, historique, positions, signets, collections, notes, avis, objectifs, séances, fiches et planning. Les distinctions sont calculées à partir des activités. Le temps de lecture mesure la visibilité du lecteur par intervalles de cinq secondes, pas l’attention réelle.

Les données personnelles locales ne sont pas chiffrées par l’application. Ne pas utiliser ce prototype pour des informations sensibles. Il n’existe ni récupération du mot de passe, ni sauvegarde cloud, ni migration automatique entre appareils. Effacer les données de l’application peut entraîner leur perte.

## Firebase et perspectives

Cette édition fonctionne sans Firebase. Aucun projet connecté, aucune base distante et aucune clé à installer. Les fichiers `firestore.rules` et `database.rules.json` ferment tous les accès clients par défaut et ne sont pas déployés.

Pour une future variante cloud, utiliser un **projet dédié** sur [Spark](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans), sans facturation. Activer uniquement le fournisseur e-mail/mot de passe et les bases disponibles gratuitement, puis enregistrer l’application Android, configurer FlutterFire et développer les adaptateurs avant toute mise en ligne. Tester les règles dans les émulateurs. Isoler les données privées par UID et vérifier côté serveur les invitations, la capacité, le rôle de l’hôte et l’appartenance à chaque salon. Les fichiers actuels ne suffisent pas à activer une synchronisation distante.

Pistes suivantes : tests sur plusieurs marques Android, reconnexion après suspension, export et sauvegarde personnelle, accessibilité renforcée, puis éventuelle modération centralisée. Pas d’administration cloud, de réseau social public ou de publication de récits dans cette édition.

## Tests et attribution

Pour reproduire les captures sur Windows, définir `FLUTTER_ROOT` sur le dossier du SDK Flutter puis lancer `flutter test --dart-define=SHOTS=true test/widget_test.dart --plain-name Accueil`. Le rendu utilise les polices locales Arial et Georgia ainsi que les icônes Material du SDK. Les images seront régénérées dans `docs/`.

Les tests couvrent les comptes, la reprise locale, la navigation, le lecteur, les favoris, les commandes de focus, les messages et le dessin. Des clients TCP distincts communiquent en boucle locale pour vérifier les invitations, les limites, la synchronisation et la modération. Cela ne valide ni une liaison Wi-Fi entre téléphones physiques ni un appel réel.

Textes et illustrations créés pour UMP Library avec assistance générative. « Plume UMP » et « Atelier UMP » sont des signatures éditoriales internes. Les couvertures sont dessinées par Flutter. Aucun extrait de livre commercial ni visuel récupéré sur Internet. Flutter, Material Icons, shared_preferences, cryptography et url_launcher conservent leurs licences respectives disponibles dans leurs distributions. Aucune licence de redistribution des contenus originaux n’est accordée ici.
