# mSCREENS

Gestion de plusieurs écrans (macOS 14+, Swift / SwiftUI, SwiftPM). DESKTOP MAC TOOLKIT.
**Interface : copie conforme de `maquettes/detail.html` (maquette validée), couleurs de Socle.** Aucun écart sans accord
préalable. Architecture et étapes : `maquettes/ARCHITECTURE.md`. Mesures sur la machine : `prototypes/RESULTATS.md`.
Avant de livrer : `--capture` (vraie fenêtre) et comparaison avec la maquette à 1100 × 740, clair et sombre.

- Cœur testable : `Sources/mSCREENSCore` ; `swift test`. Appli : `Sources/mSCREENS`.
- `./build.sh dev` : `build/mSCREENS-dev.app` (`com.starbudweiser.mSCREENS.dev`, données `mSCREENS-dev`).
  Essai discret : `open -g -n --env MSCREENS_QUIET=1 build/mSCREENS-dev.app`.
- Sans fenêtre : `…/MacOS/mSCREENS --selftest` ; `--capture <dossier>` (`MSCREENS_LANG`, `MSCREENS_DATA_DIR`).
- `./build.sh` : installe dans Applications Personnelles. `./release.sh` : notarise et publie (sur demande seulement).
- Textes : `tools/gen_strings.py` (4 langues) ; ne pas éditer les `.strings` à la main.
- `Socle.swift`, `Updater.swift`, `UpdaterView.swift` : copies, ne pas les modifier ici.
- Partage avec mDESK : mSCREENS ne mémorise ni fenêtres ni icônes du bureau.
- Ne jamais poser d'info-bulle sur l'icône de barre de menus (macOS 27 peut la laisser affichée).

## État

Étapes 1 à 5 faites (30/11/2026) : disposition, profils, service, présence, resynchronisation des menus, image et son,
large + portrait (`--windowtest <bundle id>` place la première fenêtre de cette appli puis la remet).
Menus et Dock : une infobulle ne se ferme pas de l'extérieur (bouton « Relancer »).
DDC : le BenQ répond, le Legion non (repli par table gamma). `--imagetest` écrit brièvement sur les écrans puis rétablit.
Résolutions : modes et rotation faits (`--modetest` les essaie puis les annule, visible à l'écran : demander avant). Lire l'orientation par
`DisplayModes.orientation` (MonitorPanel) : `CGDisplayRotation` reste en retard, et vérifier l'état réel après tout essai.
Les PDF de `docs/` décrivent la 1.3 : à compléter avant la prochaine publication.
Reste, après prototypes (`prototypes/affichage.swift virtuel|extinction`, avec accord) : HiDPI par écran virtuel, écrans
virtuels, extinction d'un écran.
