"""mSCREENS, document « Conception » (FR | EN) : architecture, protocoles, mesures sur machine, sécurités et limites."""
from socle_pdf import *


def box(t, sub, color="#fffdf9", ink="#26231e"):
    return f'<div style="background:{color};color:{ink};border:.6pt solid #ddd5c8;border-radius:8px;padding:6px 8px;text-align:center;font-size:9.6pt;line-height:1.3"><b style="display:block;font-size:11pt">{t}</b>{sub}</div>'


def diagram():
    arrow = '<div style="text-align:center;color:var(--accent);font-size:15pt;line-height:1.2">↓</div>'
    events = "".join(box(*b) for b in [("Écrans · Screens", "branchement, réveil"), ("Clavier · Keys", "interception"), ("Horaires · Schedules", "chaque jour"), ("Interface · UI", "fenêtre, panneau")])
    modules = "".join(box(*b) for b in [("Displays", "CoreGraphics"), ("ImageController", "DDC/CI · gamma"), ("MenuResync", "Accessibilité"), ("Service", "SMAppService")])
    return (f'<div class="grid4">{events}</div>{arrow}{box("AppModel", "état observable · observable state", "#26231e", "#f6f2ea")}{arrow}<div class="grid4">{modules}</div>{arrow}'
            f'{box("mSCREENSCore", "logique pure et testée · pure, tested logic : géométrie, profils, trames DDC, gamma, horaires, resynchronisation", "#f1e2d6")}')


d = Doc("conception", ("Conception", "Design file"), "cover-conception.jpg")
d.cover(("Le dossier de conception : architecture, protocoles, mesures sur machine, sécurités et limites.",
         "The design file: architecture, protocols, measures on real hardware, safeguards and limits."))

d.toc()

d.opener("1", ("Architecture", "Architecture"),
         ("Swift et SwiftUI, une logique pure et testée au centre, des modules qui parlent aux écrans, au clavier et à macOS.",
          "Swift and SwiftUI, pure tested logic at the centre, modules that talk to screens, keyboard and macOS."),
         "cover-conception.jpg", ("Architecture", "Architecture"))

d.add(title(("Architecture", "Architecture"), ("Des événements aux écrans", "From events to screens")) +
      full_fig(diagram(), ("Flux principal", "Main flow"), width="190mm") +
      text("Swift et SwiftUI, avec AppKit pour la fenêtre, le panneau et la barre de menus. Swift Package Manager, sans dépendance externe.",
           "Swift and SwiftUI, with AppKit for the window, panel and menu bar. Swift Package Manager, no external dependency."),
      ("Architecture", "Architecture"))

d.add(title(("Modules", "Modules"), ("Qui fait quoi", "Who does what")) +
      table((["Module", "Rôle"], ["Module", "Role"]),
            [(["Displays", "Liste des écrans, disposition (CoreGraphics)"], ["Displays", "Screen list, arrangement (CoreGraphics)"]),
             (["DDCService", "Canaux DDC/CI, rapprochés des écrans par l'EDID"], ["DDCService", "DDC/CI channels, matched to screens by EDID"]),
             (["ImageController", "Réglages, écritures en file, gamma, entrées, horaires"], ["ImageController", "Settings, queued writes, gamma, inputs, schedules"]),
             (["MediaKeys", "Touches de luminosité et de volume (CGEventTap)"], ["MediaKeys", "Brightness and volume keys (CGEventTap)"]),
             (["MenuResync", "Lecture de la barre et resynchronisation"], ["MenuResync", "Menu bar reading and resync"]),
             (["WideController · CursorTap", "Passage du curseur, zones, raccourci, règles"], ["WideController · CursorTap", "Pointer crossing, zones, shortcut, rules"]),
             (["Windows", "Fenêtres des autres applis (Accessibilité)"], ["Windows", "Other apps' windows (Accessibility)"]),
             (["BarController", "Dock, infobulles, icônes masquées"], ["BarController", "Dock, tooltips, hidden icons"]),
             (["ResolutionController", "Modes et rotation, retour automatique"], ["ResolutionController", "Modes and rotation, automatic revert"]),
             (["Presence", "Icône, panneau, menu"], ["Presence", "Icon, panel, menu"]),
             (["Service", "Agent de session (SMAppService)"], ["Service", "Session agent (SMAppService)"]),
             (["Updater", "Mises à jour signées et notariées"], ["Updater", "Signed and notarized updates"]),
             (["mSCREENSCore", "Logique sans AppKit, couverte par les tests"], ["mSCREENSCore", "AppKit-free logic, covered by tests"])]) +
      note(("Partage des rôles : mSCREENS agit sur les écrans ; mDESK mémorise les fenêtres et les icônes du bureau.", "Split of roles: mSCREENS acts on screens; mDESK remembers windows and desktop icons.")),
      ("Modules", "Modules"))

d.chapter("2", ("Image, son et résolutions", "Picture, sound and resolutions"))
d.add(title(("DDC/CI", "DDC/CI"), ("Parler à l'écran", "Talking to the screen")) +
      text("Sur Apple Silicon, le bus passe par <code>IOAVService</code>, une API privée aussi utilisée par MonitorControl. Les échanges se font un par un sur une file dédiée ; pendant un glissement, seule la dernière valeur part.",
           "On Apple Silicon the bus goes through <code>IOAVService</code>, a private API also used by MonitorControl. Exchanges run one at a time on a dedicated queue; while dragging, only the latest value is sent.", tags=True) +
      table((["Code", "Réglage"], ["Code", "Setting"]),
            [(["<code>0x10</code>", "Luminosité"], ["<code>0x10</code>", "Brightness"]), (["<code>0x12</code>", "Contraste"], ["<code>0x12</code>", "Contrast"]),
             (["<code>0x62</code>", "Volume"], ["<code>0x62</code>", "Volume"]), (["<code>0x60</code>", "Entrée vidéo"], ["<code>0x60</code>", "Video input"]),
             (["<code>0xF3</code>", "Demande du texte de capacités (liste des entrées)"], ["<code>0xF3</code>", "Capability string request (input list)"])]) +
      table((["Mesure du 30/11/2026", "Résultat"], ["Measured on 30/11/2026", "Result"]),
            [(["Écran 34 pouces", "Répond : luminosité 100 → 98 → 100 ; quatre entrées"], ["34-inch screen", "Answers: brightness 100 → 98 → 100; four inputs"]),
             (["Écran 24 pouces en portrait", "Aucune réponse : repli logiciel"], ["24-inch portrait screen", "No answer: software fallback"])]),
      ("DDC/CI", "DDC/CI"))

d.add(title(("Logiciel", "Software"), ("Gamma, liaison, horaires", "Gamma, linking, schedules")) +
      text(["La table gamma d'origine de chaque écran, calibration comprise, est relevée puis multipliée par des gains. La lumière ne descend jamais sous 10 %. La chaleur retire jusqu'à 50 % de bleu et 22 % de vert. Dès qu'un écran redevient neutre, la table de macOS est rétablie.",
            "La luminosité liée garde les écarts entre écrans : un écran qui bute à 0 retrouve le sien ensuite.",
            "Les horaires sont vérifiés toutes les 20 secondes ; sur l'intervalle écoulé, seul le plus récent s'applique."],
           ["Each screen's original gamma table, calibration included, is read and then multiplied by gains. Light never drops below 10%. Warmth removes up to 50% of blue and 22% of green. As soon as a screen is neutral again, the macOS table is restored.",
            "Linked brightness keeps the offsets between screens: one that hits 0 gets its own back afterwards.",
            "Schedules are checked every 20 seconds; over the elapsed interval, only the latest one applies."], tags=True) +
      note(("Mesuré : une atténuation de 20 % fait passer le maximum de la table de 1,00 à 0,83 sur les deux écrans, puis retour à 1,00.", "Measured: 20% dimming moves the table maximum from 1.00 to 0.83 on both screens, then back to 1.00.")),
      ("Logiciel", "Software"))

d.add(title(("Résolutions", "Resolutions"), ("Pouvoir toujours revenir", "Always able to go back")) +
      text(["Les modes passent par CoreGraphics. Un essai est appliqué « pour l'application seulement » : si elle s'arrête, macOS revient à la configuration enregistrée. La confirmation le rend permanent.",
            "La rotation passe par MonitorPanel, une API privée. Après une rotation, <code>CGDisplayRotation</code> peut rester en retard : l'orientation est lue en direct. Lors d'un premier essai, cette lecture en retard avait laissé un écran retourné."],
           ["Modes go through CoreGraphics. A trial is applied “for this app only”: if it stops, macOS returns to the saved configuration. Confirming makes it permanent.",
            "Rotation goes through MonitorPanel, a private API. After a rotation, <code>CGDisplayRotation</code> can lag: the orientation is read live. During a first trial, that stale reading had left a screen upside down."], tags=True) +
      table((["Mesure du 30/11/2026", "Résultat"], ["Measured on 30/11/2026", "Result"]),
            [(["Résolution 1080 × 1920 → 900 × 1600", "appliquée puis annulée"], ["Resolution 1080 × 1920 → 900 × 1600", "applied, then reverted"]),
             (["Rotation 90° → 270°", "retour seul à 90° après 15 s"], ["Rotation 90° → 270°", "back to 90° on its own after 15 s"])]),
      ("Résolutions", "Resolutions"))

d.chapter("3", ("Curseur, menus et Dock", "Pointer, menus and Dock"))
d.add(title(("Curseur et zones", "Pointer and zones"), ("Géométrie réelle", "Real geometry")) +
      text(["Chaque écran reçoit une hauteur sur le bureau, en millimètres sous le haut de l'écran principal. Au passage, la position du curseur est convertie en millimètres puis dans les points de l'écran d'arrivée. Une interception des déplacements impose cette position.",
            "Les zones sont des parts de la surface utile de l'écran. Les fenêtres des autres applis sont déplacées par l'Accessibilité."],
           ["Each screen gets a height on the desk, in millimetres below the top of the main screen. At the crossing, the pointer position is converted to millimetres, then into the destination screen's points. A tap on pointer moves enforces that position.",
            "Zones are shares of the screen's usable area. Other apps' windows are moved through Accessibility."], tags=True) +
      table((["Mesure du 30/11/2026", "Résultat"], ["Measured on 30/11/2026", "Result"]),
            [(["Large y = 28 vers le portrait (calcul)", "arrivée y = 131"], ["Wide y = 28 to portrait (computed)", "lands at y = 131"]),
             (["Haut du portrait, hors passage (calcul)", "arrivée y = 0 sur le large"], ["Top of portrait, outside (computed)", "lands at y = 0 on the wide screen"]),
             (["Fenêtre d'essai placée puis envoyée", "voulu et obtenu à 1 point près"], ["Test window placed, then sent", "wanted and obtained within 1 point"])]),
      ("Curseur et zones", "Pointer and zones"))

d.add(title(("Menus", "Menus"), ("Cause et remède", "Cause and cure")) +
      text(["Sous macOS 27, <code>MenuBarAgent</code> dessine un groupe par icône (position affichée) qui contient le bouton de l'appli (position crue). Le 29/11/2026, quatre icônes sur 24 étaient décalées de 1095 à 1351 points ; le menu s'ouvrait sous la position crue.",
            "L'essai de correction ajoute une icône temporaire, l'élargit de 24 à 90 points, la rétrécit et la retire : 0 icône décalée ensuite. Un seul essai concluant à ce jour."],
           ["On macOS 27, <code>MenuBarAgent</code> draws one group per icon (shown position) containing the app's button (believed position). On 29/11/2026, four icons out of 24 were off by 1095 to 1351 points; the menu opened under the believed position.",
            "The cure adds a temporary icon, widens it from 24 to 90 points, shrinks it and removes it: no misplaced icon afterwards. One successful trial so far."], tags=True) +
      table((["Règle", "Valeur"], ["Rule", "Value"]),
            [(["Écart signalé", "au-delà de 60 points"], ["Reported offset", "above 60 points"]),
             (["Après un changement d'écran actif", "1 s de stabilité, 5 s au moins entre deux passages"], ["After the active screen changes", "1 s settled, at least 5 s between runs"]),
             (["Pendant un clic ou un glissement", "rien ne bouge"], ["During a click or drag", "nothing moves"]),
             (["Sans Accessibilité", "correction au retour sur l'écran principal"], ["Without Accessibility", "correction when returning to the main screen"])]),
      ("Menus", "Menus"))

d.add(title(("Dock et barre", "Dock and bar"), ("Lire sans toucher", "Reading without touching")) +
      table((["Fonction", "Méthode"], ["Feature", "Method"]),
            [(["Verrou du Dock", "L'interception du curseur ramène la position à 3 points du bord des autres écrans ; le côté suit le réglage du Dock."], ["Dock lock", "The pointer tap brings the position back 3 points from other screens' edge; the side follows the Dock setting."]),
             (["Infobulles", "Liste des fenêtres : niveau 100 à 999, moins de 60 points de haut, 20 à 80 points sous le haut d'un écran ; bloquée après 8 s curseur ailleurs."], ["Tooltips", "Window list: level 100 to 999, under 60 points tall, 20 to 80 points below a screen's top; stuck after 8 s with the pointer elsewhere."]),
             (["Icônes masquées", "Barres lues dans MenuBarAgent : les icônes superposées de plus de moitié sont invisibles ; la barre la mieux garnie d'un écran fait foi."], ["Hidden icons", "Bars read from MenuBarAgent: icons overlapping by more than half are invisible; a screen's fullest bar counts."]),
             (["Raccourci", "La touche est cherchée dans la disposition de clavier en cours."], ["Shortcut", "The key is looked up in the current keyboard layout."])]) +
      note(("Mesuré le 30/11/2026 : 17 icônes comptées masquées sur un portrait de 1080 points. Ce compte n'a pas été comparé à l'œil.", "Measured on 30/11/2026: 17 icons counted as hidden on a 1080-point portrait screen. That count was not checked by eye.")),
      ("Dock et barre", "Dock and bar"))

d.chapter("4", ("Sécurités et qualité", "Safeguards and quality"))
d.add(title(("Sécurités", "Safeguards"), ("Toujours pouvoir revenir", "Always a way back")) +
      cards([("Disposition", "Retour automatique après 15 s sans confirmation, aussi quand on ferme la fenêtre.", "Arrangement", "Automatic revert after 15 s without confirmation, also when the window closes."),
             ("Entrée vidéo", "Même délai ; le canal de l'écran est gardé pour pouvoir redemander l'ancienne entrée.", "Video input", "Same delay; the screen's channel is kept so the previous input can be requested again."),
             ("Suspension", "⌃⌥⎋ arrête corrections, touches, horaires, gamma, curseur et zones. Une interception du curseur coupée par macOS reste coupée.", "Pause", "⌃⌥⎋ stops corrections, keys, schedules, gamma, pointer and zones. A pointer tap disabled by macOS stays off."),
             ("Clavier", "Seules les touches de luminosité et de volume prises en charge sont retenues.", "Keyboard", "Only the handled brightness and volume keys are held back."),
             ("Profils", "Un fichier illisible est mis de côté, jamais écrasé.", "Profiles", "An unreadable file is set aside, never overwritten."),
             ("Mises à jour", "Signature Developer ID et notarisation vérifiées avant remplacement, jamais pendant une confirmation.", "Updates", "Developer ID signature and notarization checked before replacing, never during a confirmation.")]),
      ("Sécurités", "Safeguards"))

d.add(title(("Qualité et limites", "Quality and limits"), ("Ce qui est vérifié", "What is verified")) +
      table((["Vérifié", "Comment"], ["Verified", "How"]),
            [(["Logique", "38 tests automatiques (swift test)"], ["Logic", "38 automated tests (swift test)"]),
             (["Écrans réels", "<code>--imagetest</code> et <code>--modetest</code> : écriture DDC et gamma, résolution et rotation, puis rétablissement"], ["Real screens", "<code>--imagetest</code> and <code>--modetest</code>: DDC and gamma writes, resolution and rotation, then restore"]),
             (["Interface", "Captures de la vraie fenêtre comparées à la maquette"], ["Interface", "Real window captures compared with the mock-up"]),
             (["Diffusion", "Signature Developer ID, notarisation Apple"], ["Release", "Developer ID signature, Apple notarization"])]) +
      h3(("Pas encore vérifié", "Not verified yet")) +
      text("Changement réel d'entrée vidéo, touches du clavier, horaires à l'heure dite, application d'un profil qui déplace les écrans, lancement par le service, passage réel du curseur, glissement avec ⇧, ⌃⌥→ au clavier, règles à l'ouverture, verrou du Dock, relance d'une appli, liste ⌃⌥M, profil qui change résolution ou rotation, resynchronisation d'un décalage réel depuis l'appli, mise à jour automatique depuis une release GitHub.",
           "A real video input switch, keyboard keys, schedules at their time, applying a profile that moves screens, start through the service, a real pointer crossing, ⇧ dragging, ⌃⌥→ from the keyboard, rules at launch, Dock lock, relaunching an app, the ⌃⌥M list, a profile that changes resolution or rotation, resync of a real misplacement from the app, automatic update from a GitHub release.") +
      note(("Les API privées (IOAVService, lecture de MenuBarAgent) peuvent changer avec une version de macOS.", "Private APIs (IOAVService, reading MenuBarAgent) may change with a macOS release.")),
      ("Qualité", "Quality"))
