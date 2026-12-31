# Guide utilisateur de mSCREENS

Version 1.4.4, macOS 14 ou plus récent, DESKTOP MAC TOOLKIT.

mSCREENS sert à travailler avec plusieurs écrans, par exemple un écran large et un second en portrait. L'appli place les écrans, règle leur image et leur son, facilite le passage de l'un à l'autre et enregistre le tout dans des profils. Elle vit dans la barre de menus.

## Installation

1. Téléchargez le fichier `.zip` de la dernière version sur la page « Releases » de GitHub.
2. Décompressez-le, puis glissez `mSCREENS.app` dans Applications.
3. Sur la page Service, autorisez le contrôle du Mac (voir ci-dessous).
4. Activez « Lancer à l'ouverture de session » si vous voulez que l'appli soit toujours là.

macOS peut aussi demander la Surveillance de la saisie pour les touches de luminosité et de volume. L'interface existe en français, anglais, espagnol et italien.

### Autoriser le contrôle du Mac

Avec macOS 27.3 ou plus récent, le bouton « Ouvrir les réglages… » de la page Service affiche les étapes dans un petit panneau et ouvre le volet « Ignorer les protections du système et des apps ».

1. Cliquez sur +, puis sur mSCREENS sous « Demande récente ».
2. Choisissez « Ignorer les protections système ». « Choisir des apps » ne suffit pas : mSCREENS ne pourrait ni guider le curseur ni lire la barre des menus.
3. Validez chaque avertissement rouge, puis cliquez sur « Permettre d'ignorer les protections du système et des apps ».
4. Entrez votre mot de passe si macOS le demande.

Avant macOS 27.3, activez mSCREENS dans Réglages Système > Confidentialité et sécurité > Accessibilité. Une autorisation donnée avant la mise à jour vers macOS 27.3 reste valable.

## La fenêtre

La barre latérale donne accès à sept pages : Disposition, Image et son, Résolutions, Large + Portrait, Menus et Dock, Profils et Service. En haut à droite se trouvent l'état du service et le bouton « Réduire en icône ».

![Page Disposition](img/disposition-fr.png)

## Disposer les écrans

Les écrans sont dessinés à l'échelle. Glissez-en un : il se colle au bord de son voisin et s'aimante aux bords et au centre. « Modifier » permet de saisir sa position ou d'en faire l'écran principal. « Calibrer » corrige les dimensions réelles quand l'écran en annonce de fausses.

« Appliquer » change la disposition puis demande confirmation. Sans réponse en 15 secondes, la précédente revient.

## Image et son

![Page Image et son](img/image-fr.png)

Quand un écran répond au protocole DDC/CI, mSCREENS agit sur son matériel. Sinon, il travaille en logiciel.

| Réglage | Avec DDC | Sans DDC |
| --- | --- | --- |
| Luminosité | matérielle | logicielle |
| Contraste, volume | matériels, si l'écran les annonce | indisponibles |
| Sous le minimum, chaleur | logiciels | logiciels |
| Entrée vidéo | les entrées annoncées par l'écran | indisponible |

- Changer d'entrée vidéo demande une confirmation sous 15 secondes, sinon mSCREENS redemande l'ancienne. Certains écrans cessent d'écouter le Mac après la bascule : utilisez alors leurs boutons.
- La luminosité liée garde l'écart entre les écrans, même après une butée à 0 ou à 100.
- « Sous le minimum » assombrit au-delà de ce que permet l'écran, sans le rendre noir. « Chaleur » réduit le bleu et un peu de vert. Ces deux effets s'arrêtent quand vous suspendez le service ou quittez l'appli.
- Les touches de luminosité du clavier (à activer) agissent sur l'écran externe où se trouve le curseur. Le volume n'agit sur l'écran que si la sortie audio du Mac ne se règle pas. ⇧⌥ donne des pas plus fins.
- Deux horaires quotidiens, désactivés au départ : 21 h (luminosité 30 %, chaleur 45 %) et 8 h (luminosité 62 %, chaleur 0 %). Un clic sur la ligne change l'heure et les valeurs.
- Un indicateur s'affiche brièvement en bas de l'écran réglé par les touches ou un horaire.

## Résolutions et rotation

![Page Résolutions](img/resolutions-fr.png)

Chaque écran liste ses modes, celui en cours en premier. Un clic applique le mode ; sans réponse en 15 secondes, le précédent revient. La rotation (0, 90, 180 ou 270 degrés) concerne les écrans secondaires, et sa confirmation peut être désactivée. Réglages Système, rubrique Moniteurs, permet aussi de rétablir l'orientation.

Les blocs grisés de la page ne sont pas encore disponibles.

## Large + Portrait

![Page Large + Portrait](img/wide-fr.png)

Tout est désactivé au départ.

- Dans le dessin « taille physique », faites glisser le portrait jusqu'à sa vraie hauteur sur le bureau. « Alignement physique » fait alors entrer le curseur à la même hauteur réelle.
- « Zones hors passage » : en haut et en bas du portrait, le curseur rejoint le bord le plus proche du large.
- « Résistance au bord » demande une petite poussée, réglée par « Seuil », avant d'entrer sur le portrait.
- Choisissez une disposition de zones pour le portrait et une pour le large. Avec « Aimanter », glissez une fenêtre en maintenant ⇧ et lâchez-la sur la zone voulue.
- ⌃⌥→ envoie la fenêtre active sur l'autre écran, dans la zone de même rang.
- « Ajouter… » associe une application ouverte à un écran et une zone, appliqués à son prochain lancement.

## Menus et Dock

![Page Menus et Dock](img/menus-fr.png)

Sous macOS 27, avec plusieurs écrans, le menu d'une icône de la barre peut s'ouvrir loin d'elle. mSCREENS le détecte quand l'écran actif change ou au réveil et fait bouger brièvement la barre pour remettre les icônes en place. « Resynchroniser les menus », dans le panneau, le fait à la demande.

- Verrou du Dock : le Dock reste sur l'écran principal. ⌥ peut autoriser son déplacement.
- Infobulle bloquée : elle est signalée. « Relancer » quitte puis rouvre son application, seul moyen de la fermer.
- Icônes masquées : leur nombre apparaît dans la page et le panneau. ⌃⌥M les liste et ouvre leur menu, si macOS le permet.

## Profils

![Page Profils](img/profiles-fr.png)

« Enregistrer l'état actuel » garde la disposition, l'écran principal, les résolutions et la rotation, la luminosité, le contraste, le volume, les entrées, les zones, le curseur et le verrou du Dock. Un profil peut s'appliquer seul au branchement de ses écrans (un seul profil automatique par ensemble d'écrans). Les fenêtres et les icônes du bureau ne sont pas mémorisées : c'est le rôle de mDESK.

## Service et panneau

Un clic sur l'icône de la barre de menus ouvre le panneau : curseurs par écran, profils, correction des menus et suspension. Un clic droit ouvre un menu court.

![Panneau](img/panneau-fr.png)

Sur la page Service, vous choisissez la présence (barre de menus, Dock, les deux ou aucune icône), le lancement à l'ouverture de session et la relance après un plantage. Sans icône, relancer mSCREENS rouvre la fenêtre. La recherche de mise à jour se fait chaque jour sur GitHub, avec installation automatique facultative.

⌃⌥⎋ suspend les corrections, les touches, les horaires et les effets logiciels.

## Dépannage

| Constat | Que faire |
| --- | --- |
| « DDC à vérifier » | Activez DDC/CI dans le menu de l'écran, essayez un autre câble ou port. La luminosité reste réglable en logiciel. |
| Touches sans effet | Vérifiez l'autorisation de contrôler le Mac et l'interrupteur des touches. |
| Menu toujours décalé | Lancez « Resynchroniser les menus ». |
| Curseur gênant | Suspendez le service (⌃⌥⎋) ou coupez les réglages du passage. |
| Fenêtre hors zone | Vérifiez l'autorisation de contrôler le Mac et maintenez ⇧ jusqu'au lâcher. |
| Le Dock bouge encore | Vérifiez l'autorisation de contrôler le Mac et que ⌥ n'est pas enfoncée. |
| Couleurs étranges | Suspendez le service ou remettez la chaleur à 0. |

## Licence

mSCREENS est gratuit, sous licence MIT, fourni en l'état et sans garantie. Vous pouvez soutenir le projet sur [GitHub Sponsors](https://github.com/sponsors/starbudweiser) ; c'est facultatif.
