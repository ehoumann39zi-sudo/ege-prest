# Créances – application iPhone / iPad (code source iOS)

Application native iOS (Swift + WKWebView) qui reprend exactement l'appli « Suivi des créances » :
code d'accès à 4 chiffres, On me doit / Je dois, paiements partiels, charges du mois automatiques
(courant, Canal+, loyer, salaires 2ERK), rapport, sauvegarde, sonnerie à l'ouverture, bouton Fermer.

## Contenu

```
Creances.xcodeproj/          Projet Xcode (ouvrir ce fichier)
Creances/AppDelegate.swift   Démarrage de l'appli, notifications
Creances/WebViewController.swift   Affichage de l'appli, stockage, pont iOS (notifications, Fermer)
Creances/Web/index.html      L'application elle-même (même code que la version en ligne)
Creances/Assets.xcassets     Icône et couleur de démarrage
Creances/Info.plist          Nom affiché « Créances », iOS 15 minimum
.github/workflows/build-ipa.yml   Fabrique le fichier .ipa sur GitHub (sans Mac)
```

Identifiant de l'appli : `com.ege.creances` (modifiable dans Xcode › Signing & Capabilities).

## Installer sur l'iPhone

Apple n'autorise pas l'installation d'un fichier comme un APK Android : l'appli doit être signée.
Trois façons, de la plus simple à la plus durable :

### 1. Avec un Mac (gratuit)
1. Installer **Xcode** (App Store du Mac).
2. Ouvrir `Creances.xcodeproj`.
3. Onglet *Signing & Capabilities* › *Team* : choisir votre identifiant Apple (Add Account…).
4. Brancher l'iPhone en USB, le choisir en haut, puis ▶ (Run).
5. Sur l'iPhone : Réglages › Général › VPN et gestion de l'appareil › faire confiance au développeur.
   Activer aussi Réglages › Confidentialité et sécurité › **Mode développeur**.

Avec un identifiant Apple gratuit, l'appli doit être réinstallée tous les 7 jours (les données restent).

### 2. Sans Mac, depuis un PC Windows
1. Mettre ce dossier dans un dépôt GitHub : l'action « Construire l'IPA iPhone » fabrique `Creances.ipa`
   (onglet *Actions* › dernière exécution › *Creances-ipa*).
2. Installer **Sideloadly** sur le PC, brancher l'iPhone, glisser `Creances.ipa`, entrer votre identifiant Apple.
3. Faire confiance au développeur sur l'iPhone (comme ci-dessus).

### 3. Compte Apple Developer (99 $/an)
Plus de limite des 7 jours ; distribution par TestFlight possible.

## Les données
- Elles sont enregistrées **sur l'iPhone** (comme la version APK).
- Pour reprendre les lignes de la version en ligne ou de l'ordinateur : dans l'autre version,
  Réglages › **Copier la sauvegarde**, envoyez-vous le texte (WhatsApp…), puis dans l'appli iPhone
  Réglages › coller › **Restaurer**.
- Gardez une sauvegarde récente : si le code est oublié, il faut réinstaller l'appli.

## Version synchronisée (sans installation)
Le lien en ligne de l'appli s'ouvre aussi dans **Safari** › Partager › « Sur l'écran d'accueil » :
il est alors synchronisé avec l'ordinateur (connexion au compte Claude requise).
