<p align="center"><img src="docs/icon.png" width="96" alt=""></p>

# Ça roule ?

App Android (Flutter) : tu l'ouvres et tu sais tout de suite si tu peux sortir le vélo près de chez toi aujourd'hui, et à quelle heure.

**[Télécharger l'APK](https://github.com/Jarod-G/ca-roule/releases/latest/download/ca-roule.apk)** · [Page de l'app](https://jarod-g.github.io/ca-roule/)

## Ce que fait l'app

- Récupère la météo heure par heure là où tu es ([Open-Meteo](https://open-meteo.com/), gratuit, sans clé API).
- Note chaque heure de 0 à 100 : ressenti, vent et rafales, pluie et risque d'averse, orages, neige, verglas, brouillard, durée du jour.
- Cherche le meilleur créneau d'ici la nuit, assez long pour ta sortie, et donne un verdict : **Vas-y.**, **Jouable.** ou **Pas aujourd'hui.**
- Affiche la journée comme un profil d'étape, avec le créneau retenu en plein et la flamme rouge sur l'heure actuelle.
- Le soir, passe directement au lendemain. Garde la dernière prévision pour fonctionner hors connexion.
- Notification quand ça roule, même app fermée : une vérification par heure en arrière-plan, une notif par jour au plus, à partir de l'heure choisie (8 h par défaut).
- Réglages : ressenti minimum, vent maximum, durée de la sortie, bruine acceptée ou non, notifications.

## Structure

```
lib/
  logic/ride_advisor.dart      notation des heures, recherche du créneau, verdict
  logic/weather_codes.dart     codes météo WMO, libellés, direction du vent
  notifications/               tâche de fond (workmanager) et notification
  models/                      prévision Open-Meteo, réglages
  services/                    API météo, géolocalisation, stockage local
  ui/                          écran principal, profil d'étape, réglages
  home_controller.dart         état de l'écran
test/                          tests de la logique et de l'écran
docs/                          page de téléchargement (GitHub Pages)
```

## Développer

```bash
flutter pub get
flutter test
flutter run
```

## Publier une version

1. Monter `version:` dans `pubspec.yaml`.
2. Créer et pousser un tag : `git tag v1.1.0 && git push origin v1.1.0`.

La CI analyse, teste, construit l'APK signé et le publie dans les Releases. La page de téléchargement pointe toujours vers la dernière release.

La signature utilise les secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD` et `KEY_ALIAS`. Garde une copie de la clé : sans elle, les mises à jour ne s'installent plus par-dessus l'ancienne version.

## Crédits

Météo : [Open-Meteo](https://open-meteo.com/) (CC BY 4.0). Polices : Barlow et Barlow Condensed (SIL Open Font License).
