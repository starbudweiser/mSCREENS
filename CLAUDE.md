# mSCREENS

Gestion de plusieurs écrans (macOS 14+, Swift / SwiftUI, SwiftPM). DESKTOP MAC TOOLKIT.
Design Flat Mat des maquettes validées (`maquettes/detail.html`), architecture et étapes dans `maquettes/ARCHITECTURE.md`,
mesures sur la machine dans `prototypes/RESULTATS.md`.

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

Étape 1 faite (30/11/2026) : disposition, profils, service, présence, resynchronisation des menus.
Reste : image et son (DDC), large + portrait, verrou du Dock, résolutions avancées.
