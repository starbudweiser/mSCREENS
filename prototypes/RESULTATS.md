# Prototypes mSCREENS : résultats du 29/11/2026

Machine : M5 Max, macOS 27.2, BenQ PD3420Q (principal) et Legion 24-15 (portrait, à droite).

Compiler un prototype : `swiftc -swift-version 5 <fichier>.swift -o <sortie>`.

## Menus mal placés et infobulles bloquées (`menubar`, `hittest`, `desync`)

Sur 24 icônes lues, 4 sont désynchronisées : MenuBarAgent les affiche à un endroit, l'appli les croit ailleurs.

| Appli | Affichée (centre x) | Crue par l'appli | Écart |
|---|---|---|---|
| wCLAUDE | 2072 | 3423 | 1351 pt |
| mSPACES (un séparateur) | 2102 | 3427 | 1325 pt |
| hdCLEANER | 2211 | 3344 | 1133 pt |
| qNOTES | 2326 | 3421 | 1095 pt |

- Le menu de wCLAUDE vu sur la capture (x 3017 à 3434) s'ouvre sous la position crue. La cause du menu est établie.
- Les deux infobulles bloquées viennent de mSPACES et qNOTES, toutes deux désynchronisées. Le lien de cause à effet est
  très probable, pas démontré.
- Les quatre icônes touchées sont les quatre les plus à gauche.
- wCLAUDE, relancé à 13:09, est resté désynchronisé : relancer une appli ne suffit pas.
- **Le décalage suit l'écran actif.** À 13:22:03, barre du portrait active : l'icône d'essai et les icônes lues se
  trouvaient sur la barre du Legion (x ≥ 3440), 15 icônes seulement, aucune désynchronisée, aucune infobulle.
  À 13:22:20, BenQ de nouveau actif : les 4 mêmes applis désynchronisées, aux mêmes positions.
- Explication probable, non démontrée : ces icônes ne tiennent pas sur la barre de 1080 points du portrait, macOS les
  range juste à gauche de x = 3440 (le bord droit du BenQ) et ne les replace pas au retour.

Ce que mSCREENS peut faire :
- Détecter : oui, de façon directe, avec l'autorisation Accessibilité.
- Déplacer l'icône d'une autre appli par Accessibilité : non (position en lecture seule, seule action `AXPress`).
- Redémarrer MenuBarAgent : non essayé, et le défaut reviendrait sans doute au changement d'écran suivant.
- Réduire le nombre d'icônes pour qu'elles tiennent sur le portrait : **à tester**.
- Réglage macOS « Les écrans disposent d'espaces distincts » désactivé (une seule barre) : **à tester**, il change aussi
  le comportement du plein écran.
- Dans nos applis : ouvrir le menu en coordonnées d'écran d'après la position du curseur
  (`menu.popUp(positioning: nil, at: point, in: nil)`) au lieu du bouton. **Non testé.**

## DDC/CI (`ddc`)

| Écran | Lecture | Écriture |
|---|---|---|
| BenQ PD3420Q | luminosité 100, contraste 50, volume 0, entrée 19 | oui : 100 → 98 → 100, relu |
| Legion 24-15 | aucune réponse | non testable |

Legion : vérifier le réglage DDC/CI dans le menu de l'écran et le câble. Repli : table gamma (lisible, 256 points).

## Affichage (`displays`)

- Modes natifs : BenQ 67 (60 Hz à la résolution actuelle), Legion 159 (50 à 240 Hz).
- HiDPI natif : au plus 1920 × 1080 sur le BenQ, 600 × 800 sur le Legion. Les modes plus grands (2752 × 1152 dans la
  maquette) exigeraient un écran virtuel.
- Rotation : `MPDisplayMgr` présent, les deux écrans se déclarent modifiables. Changement réel **non testé**.
- Écrans virtuels : classes `CGVirtualDisplay` présentes. Création **non testée** (elle reconfigure l'affichage).

## Non prototypé

Alignement physique du curseur et verrou du Dock : techniques publiques (`CGEventTap`), à valider pendant le
développement.

## Correction essayée dans qNOTES (29/11/2026)

- `qNOTESCore/MenuAnchor.swift` : au clic, si le curseur est hors de la fenêtre connue de l'icône, le menu et le volet
  s'ouvrent sous le curseur. 4 tests ajoutés, 40 tests réussis, `--selftest` réussi. Version locale installée.
- Le clic réel sur une icône décalée reste à essayer.
- Après l'installation (qNOTES quitté puis relancé), `desync` lit 0 icône désynchronisée sur 23, wCLAUDE compris.
  Piste à vérifier : faire bouger la barre (retirer ou élargir une icône) resynchronise les icônes. Si elle se
  confirme, mSCREENS pourrait corriger aussi les applis des autres.

## Resynchronisation depuis l'extérieur (`resync`, 29/11/2026) : réussie

- Avant : 4 icônes désynchronisées. `resync 300` ajoute une icône d'essai à droite d'elles (x = 2994), l'élargit, la
  rétrécit, puis la retire. Après : 0 sur 24.
- Observé aussi à la relance de hdCLEANER : les icônes situées à sa gauche se sont resynchronisées.
- Conséquence : mSCREENS peut corriger toutes les applis, sans les modifier. Il suffit d'une icône placée à droite
  (sa propre icône) dont il fait varier la largeur quand l'écran actif change. Un seul essai concluant : à confirmer
  dans le service (déclencheur, position de l'icône, effet sur les infobulles).

## Infobulles (`tooltips`, 29/11/2026)

- Deux infobulles (mSPACES, qNOTES) restaient affichées avec 0 icône désynchronisée et le curseur loin. La
  resynchronisation ne les efface pas.
- Seul remède trouvé : ne pas poser d'infobulle sur l'icône. Fait dans mSPACES (l'aide passe dans le menu), qNOTES et
  wCLAUDE, comme hdCLEANER le faisait déjà. Relancer l'appli efface une infobulle déjà bloquée.
- mSCREENS ne pourra pas corriger ce défaut dans les applis des autres.
