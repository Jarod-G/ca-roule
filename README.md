<p align="center"><img src="docs/icon.png" width="96" alt=""></p>

# Go Vélo

App Android (Flutter) : tu l'ouvres et tu sais tout de suite si tu peux sortir le vélo près de chez toi aujourd'hui, et à quelle heure.

**[Télécharger l'APK](https://jarod-g.github.io/go-velo/)** · [Releases](https://github.com/Jarod-G/go-velo/releases)

## Ce que fait l'app

- Récupère la météo heure par heure là où tu es ([Open-Meteo](https://open-meteo.com/), gratuit, sans clé API).
- Note chaque heure de 0 à 100 : ressenti, vent et rafales, pluie et risque d'averse, orages, neige, verglas, brouillard, durée du jour, pluie des dernières 24 h, qualité de l'air.
- Adapte le verdict au vélo : **gravel** (la boue compte), **route** (vent et chaussée mouillée comptent plus), **ville** (plus tolérant).
- Cherche le meilleur créneau d'ici la nuit, assez long pour ta sortie, et donne un verdict : **Vas-y.**, **Jouable.** ou **Non.**
- Affiche la journée comme un profil d'étape, avec le créneau retenu en plein et la flamme rouge sur l'heure actuelle.
- Conseils avant de partir : tenue selon le ressenti, sens de départ pour rentrer vent dans le dos, lumières si le créneau finit près du coucher du soleil, boue, pollen.
- Aperçu des 7 prochains jours ; touche un jour pour le voir en détail.
- Widget d'écran d'accueil avec le verdict et le créneau.
- Notification quand c'est le moment, même app fermée : une vérification par heure en arrière-plan, une notif par jour au plus, à partir de l'heure choisie (8 h par défaut).

## Données

Pas de compte, pas de pub, pas de statistiques. Les réglages et la dernière prévision restent sur le téléphone. Seules les coordonnées (approximatives) sont envoyées à Open-Meteo pour obtenir la météo et la qualité de l'air. En arrière-plan, l'app réutilise la dernière position connue et ne demande pas la localisation.

## Structure

```
lib/
  logic/ride_advisor.dart      notation des heures, créneau, verdict, conseils
  logic/weather_codes.dart     codes météo WMO, libellés, direction du vent
  models/                      prévision, qualité de l'air, réglages
  services/                    API Open-Meteo, géolocalisation, cache local
  background/                  tâche horaire, widget, notification
  ui/                          écran principal, profil d'étape, semaine, réglages
  home_controller.dart         état de l'écran
android/.../GoVeloWidget.kt    widget d'écran d'accueil
test/                          tests de la logique, de l'écran, du widget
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
2. Créer une release sur GitHub avec un nouveau tag (`v2.1.0`…).

La CI analyse, teste, construit l'APK et l'ajoute à la release. La page de téléchargement pointe vers la release la plus récente qui a un APK.

## Crédits

Météo et qualité de l'air : [Open-Meteo](https://open-meteo.com/) (CC BY 4.0). Polices : Barlow et Barlow Condensed (SIL Open Font License).
