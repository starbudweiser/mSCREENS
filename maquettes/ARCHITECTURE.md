# mSCREENS : architecture proposée (à valider)

Design : Flat Mat, clair et sombre. Icône de barre de menus monochrome. 4 langues (fr, en, es, it).
Appli du DESKTOP MAC TOOLKIT, Swift / SwiftUI et AppKit, Swift Package Manager, macOS 14 ou plus récent.

## Partage des rôles avec mDESK

| Sujet | mSCREENS | mDESK |
|---|---|---|
| Disposition, résolutions, rotation, image, son | oui | non |
| Curseur, zones et règles de placement en direct | oui | non |
| Menus, infobulles, Dock | oui | non |
| Mémoire et restauration des fenêtres | non | oui |
| Mémoire et restauration des icônes du bureau | non | oui |

Aucune modification de mDESK n'est nécessaire : il réagit déjà aux changements d'écrans.

Point à surveiller : les règles par application de mSCREENS agissent à l'ouverture d'une appli seulement.
Elles se taisent pendant les 10 secondes qui suivent un changement d'écrans ou un réveil, pour laisser
mDESK restaurer ses dispositions.

## Modules

- `mSCREENSCore` (logique pure, testée) : modèles d'écrans et de profils, correspondance du curseur,
  géométrie des zones, déclencheurs, trames DDC/CI, textes.
- `Displays` : liste et changements d'écrans, disposition, modes (CoreGraphics).
- `DDC` : luminosité, contraste, volume, entrée vidéo (IOAVService, API privée, comme MonitorControl).
- `Dimming` : atténuation et chaleur par tables gamma, repli sans DDC.
- `VirtualDisplay` : HiDPI et écrans virtuels (CGVirtualDisplay, API privée).
- `Rotation` : orientation (API privée).
- `Pointer` : interception du curseur (CGEventTap), alignement physique, résistance, verrou du Dock.
- `Zones` : aimantation et déplacement des fenêtres (Accessibilité), raccourcis, règles.
- `MenuWatch` : détection des menus mal placés et des infobulles bloquées (liste des fenêtres).
- `Profiles` : enregistrement, application, déclencheurs (écrans, horaire, raccourci, appli).
- `Presence` : icône de barre de menus, Dock, les deux ou aucune ; panneau ouvert sous l'icône.
- `Service` : agent `SMAppService` (ouverture de session, relance après plantage).
- `Updater`, `About`, `Socle` : repris des modèles existants.

## Service système

mSCREENS tourne comme agent de session. Un démon système (root) n'a pas accès à l'affichage de
l'utilisateur et ne conviendrait pas. La fenêtre se ferme, l'agent continue. « Quitter » l'arrête vraiment.

## Données et flux

Événements (écrans, réveil, curseur, horaire) → `Profiles` et modules → état observable → fenêtre et panneau.

- `~/Library/Application Support/mSCREENS/profiles.json` : profils et règles.
- Préférences : `UserDefaults`.
- Identifiants : `com.starbudweiser.mSCREENS` et `….dev` (données séparées).
- Autorisations : Accessibilité, Surveillance de la saisie.
- Sécurité : tout changement de mode ou de rotation revient en arrière après 15 s sans confirmation ;
  `⌃⌥⎋` suspend les corrections ; l'interception du curseur se coupe si elle ne répond plus.

## Ce qui n'est pas garanti

Résultats des prototypes : voir `../prototypes/RESULTATS.md`.

Un prototype doit trancher avant de coder ces fonctions. Elles seront retirées de l'interface si elles échouent.

1. DDC/CI sur le BenQ et le Legion (dépend du câble et de l'écran).
2. Rotation, HiDPI et écrans virtuels : API privées de macOS 27.
3. Menu mal placé : l'appli croit son icône ailleurs qu'à l'écran. mSCREENS peut le détecter, pas déplacer
   l'icône d'une autre appli. Correction à tester dans nos applis : ouvrir le menu à la position du curseur.
4. Infobulles bloquées : touchent les mêmes icônes. Aucun moyen trouvé de les fermer de l'extérieur.

## Étapes

0. Prototypes des 4 points ci-dessus (Opus).
1. Socle, service, présence, disposition, profils.
2. Image et son.
3. Large + portrait.
4. Menus et Dock (selon prototypes).
5. Résolutions avancées (selon prototypes).
6. Traductions, icône, « À propos », mise à jour, scripts de build et de publication.
