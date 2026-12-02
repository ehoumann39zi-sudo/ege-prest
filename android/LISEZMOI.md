# Créances – application Android (code source)

Même application que la version iPhone et la version en ligne : code d'accès, On me doit / Je dois,
paiements partiels, charges du mois automatiques, rapport, sauvegarde, sonnerie, bouton Fermer.
Les données sont enregistrées **sur le téléphone**.

## Contenu
```
app/src/main/java/com/ege/creances/MainActivity.java   Code Android (WebView, notifications, bouton Retour)
app/src/main/assets/index.html                         L'application
app/src/main/AndroidManifest.xml                       Nom « Créances », icône, permissions
app/src/main/res/mipmap-*/ic_launcher.png              Icône
.github/workflows/build-apk.yml                        Fabrique l'APK sur GitHub
```
Android 8.0 minimum. Identifiant : `com.ege.creances`.

## Obtenir le fichier APK
**Avec GitHub (sans rien installer)** : mettez ce dossier dans un dépôt GitHub. L'action
« Construire l'APK Android » s'exécute seule ; dans l'onglet *Actions*, ouvrez la dernière exécution
et téléchargez *Creances-apk* (un .zip contenant `app-release.apk`).

**Avec Android Studio** : Fichier › Ouvrir › ce dossier, puis Build › Build APK(s).
L'APK se trouve dans `app/build/outputs/apk/`.

## Installer sur le téléphone
Envoyez l'APK sur le téléphone (WhatsApp, câble, Drive), touchez-le, autorisez
« Installer des applis inconnues » pour l'appli utilisée, puis Installer.

## Récupérer vos données
Dans l'ancienne version : Réglages › Copier la sauvegarde. Dans l'APK : Réglages › coller › Restaurer.
Gardez une sauvegarde récente : si le code est oublié, il faut effacer les données de l'appli.
