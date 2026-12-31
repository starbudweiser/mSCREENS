"""mSCREENS, document « Documentation » (FR | EN) : le guide d'utilisation."""
from socle_pdf import *

d = Doc("documentation", ("Documentation", "Documentation"), "cover-documentation.jpg")
d.cover(("Le guide d'utilisation : disposer ses écrans, régler l'image, le son et la résolution, passer d'un large à un portrait, remettre les menus à leur place, tenir le Dock et la barre de menus, enregistrer des profils.",
         "The user guide: arrange your screens, set picture, sound and resolution, work between a wide and a portrait screen, put menus back where they belong, keep the Dock and menu bar in order, save profiles."))
d.toc()

# 1 -------------------------------------------------------------------------------------------------------------------------------
d.opener("1", ("Prise en main", "Getting started"),
         ("mSCREENS s'adresse à qui travaille avec plusieurs écrans sur un Mac, par exemple un écran large et un écran en portrait.",
          "mSCREENS is for people who work with several screens on a Mac, for instance a wide screen and a portrait one."),
         "start.jpg", ("Démarrer", "Start"))

d.add(title(("Installation", "Installation"), ("En quatre étapes", "In four steps")) +
      cards([("1 · Télécharger", "Prenez le fichier <code>.zip</code> de la dernière version sur GitHub, page « Releases ».", "1 · Download", "Take the latest <code>.zip</code> from the GitHub “Releases” page."),
             ("2 · Installer", "Décompressez, puis glissez <b>mSCREENS.app</b> dans Applications.", "2 · Install", "Unzip, then drag <b>mSCREENS.app</b> into Applications."),
             ("3 · Autoriser", "Dans la page Service, autorisez le contrôle du Mac et suivez les étapes affichées.", "3 · Allow", "On the Service page, allow control of the Mac and follow the steps on screen."),
             ("4 · Lancer au démarrage", "Activez « Lancer à l'ouverture de session » pour que mSCREENS soit toujours là.", "4 · Start at login", "Turn on “Start at login” to have mSCREENS always running.")]) +
      table((["Il vous faut", "Détail"], ["You need", "Detail"]),
            [(["Un Mac", "macOS 14 ou plus récent. Testé sur Apple Silicon avec macOS 27"], ["A Mac", "macOS 14 or later. Tested on Apple Silicon with macOS 27"]),
             (["Contrôle du Mac", "Pour mesurer les menus décalés et pour les touches du clavier"], ["Control of the Mac", "To measure misplaced menus and to use the keyboard keys"]),
             (["Surveillance de la saisie", "macOS peut la demander pour les touches"], ["Input Monitoring", "macOS may ask for it for the keys"]),
             (["Langues", "Français, anglais, espagnol, italien, selon la langue du Mac"], ["Languages", "French, English, Spanish, Italian, following the Mac's language"])]),
      ("Démarrer", "Start"))

d.add(title(("Fenêtre", "Window"), ("Sept pages, une barre", "Seven pages, one bar")) +
      shot_marked("disposition", [(18.6, 3.3), (15.8, 42.4), (89, 10.5), (52.7, 29.7), (36.4, 87.5), (14.5, 96.6)],
                  [("Boutons de la fenêtre et nom de l'appli. À droite, l'état du service.", "Window buttons and app name. On the right, the service state."),
                   ("La barre latérale donne accès aux sept pages.", "The sidebar opens the seven pages."),
                   ("L'action principale de la page.", "The page's main action."),
                   ("Les écrans à l'échelle ; la barre verte marque le passage du curseur.", "Screens to scale; the green bar marks where the pointer crosses."),
                   ("Une carte par écran, avec sa couleur.", "One card per screen, in its colour."),
                   ("Le profil en cours.", "The current profile.")]),
      ("Démarrer", "Start"))

# 2 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("2", ("Disposition", "Arrangement"))
d.add(title(("Disposition", "Arrangement"), ("Placer les écrans", "Placing the screens")) +
      shot("disposition", ("Les écrans à l'échelle.", "Screens to scale."), width="122mm") +
      text(["Glissez un écran : il se colle au bord de son voisin et s'aimante aux bords et au centre. « Modifier » permet de saisir sa position ou d'en faire l'écran principal. « Calibrer » corrige les dimensions réelles quand l'écran en annonce de fausses.",
            "« Appliquer » change la disposition, puis demande confirmation. Sans réponse en 15 secondes, la précédente revient."],
           ["Drag a screen: it sticks to its neighbour's edge and snaps to edges and centre. “Edit” lets you type its position or make it the main screen. “Calibrate” fixes the physical size when a screen reports a wrong one.",
            "“Apply” changes the arrangement, then asks you to confirm. Without an answer within 15 seconds, the previous one comes back."], tags=True),
      ("Disposition", "Arrangement"))

# 3 -------------------------------------------------------------------------------------------------------------------------------
d.opener("3", ("Image et son", "Picture and sound"),
         ("Les réglages de l'écran sans toucher à ses boutons. Quand un écran répond au protocole DDC/CI, mSCREENS agit sur son matériel ; sinon il passe en logiciel.",
          "Screen settings without touching its buttons. When a screen answers the DDC/CI protocol, mSCREENS drives its hardware; otherwise it works in software."),
         "light.jpg", ("Image et son", "Picture and sound"), right=True)

d.add(title(("Réglages", "Settings"), ("Un cadre par écran", "One card per screen")) +
      shot("image", ("Ici le premier écran répond en DDC, le second non.", "Here the first screen answers over DDC, the second does not."), width="122mm") +
      table((["Réglage", "Avec DDC", "Sans DDC"], ["Setting", "With DDC", "Without DDC"]),
            [(["Luminosité", "Matérielle", "Logicielle"], ["Brightness", "Hardware", "Software"]),
             (["Contraste, volume", "Matériels, si l'écran les annonce", "Indisponibles"], ["Contrast, volume", "Hardware, if the screen offers them", "Unavailable"]),
             (["Sous le minimum, chaleur", "Logiciels", "Logiciels"], ["Below minimum, warmth", "Software", "Software"]),
             (["Entrée vidéo", "Les entrées annoncées par l'écran", "Indisponible"], ["Video input", "The inputs the screen reports", "Unavailable"])]),
      ("Image et son", "Picture and sound"))

d.add(title(("Entrées et liaison", "Inputs and linking"), ("Changer sans se piéger", "Switching without getting stuck")) +
      text(["<b>Entrée vidéo.</b> Un clic bascule l'écran, puis un bandeau demande de confirmer. Sans réponse en 15 secondes, mSCREENS redemande l'ancienne entrée. Certains écrans cessent d'écouter le Mac après la bascule : il faut alors passer par leurs boutons.",
            "<b>Lier la luminosité.</b> Chaque écran garde son écart avec les autres, même après avoir buté à 0 ou à 100.",
            "<b>Sous le minimum</b> assombrit au-delà de ce que permet l'écran, sans jamais le rendre noir. <b>Chaleur</b> réduit le bleu et un peu de vert. Ces effets disparaissent quand vous suspendez le service ou quittez l'appli."],
           ["<b>Video input.</b> One click switches the screen, then a banner asks you to confirm. Without an answer within 15 seconds, mSCREENS asks for the previous input again. Some screens stop listening to the Mac after switching: use their buttons in that case.",
            "<b>Linked brightness.</b> Each screen keeps its offset from the others, even after hitting 0 or 100.",
            "<b>Below minimum</b> darkens further than the screen allows, without ever turning it black. <b>Warmth</b> reduces blue and a little green. Both effects stop when you pause the service or quit the app."], tags=True) +
      note(("Les réglages faits avec les boutons de l'écran sont relus à l'ouverture de la page.", "Changes made with the screen's own buttons are read again when you open the page.")),
      ("Image et son", "Picture and sound"))

d.add(title(("Clavier et horaires", "Keys and schedules"), ("Agir sans ouvrir la fenêtre", "Acting without the window")) +
      text(["<b>Touches du clavier</b> (à activer). La luminosité agit sur l'écran externe où se trouve le curseur ; l'écran intégré reste géré par macOS. Le volume n'agit sur l'écran que si la sortie audio du Mac ne se règle pas, par exemple un son envoyé à l'écran. ⇧⌥ donne des pas plus fins.",
            "<b>Indicateur</b> : une petite carte en bas de l'écran réglé, pendant 1,5 seconde, pour les touches et les horaires."],
           ["<b>Keyboard keys</b> (off at first). Brightness acts on the external screen under the pointer; a built-in screen stays with macOS. Volume acts on the screen only when the Mac's audio output cannot be adjusted, for instance sound sent to the screen. ⇧⌥ gives finer steps.",
            "<b>Indicator</b>: a small card at the bottom of the adjusted screen, for 1.5 seconds, for keys and schedules."], tags=True) +
      fig((img(lang_file("indicateur", "fr")), img(lang_file("indicateur", "en"))), ("L'indicateur à l'écran.", "The on-screen indicator."), width="56mm") +
      table((["Horaire proposé", "Réglage"], ["Suggested schedule", "Setting"]),
            [(["21 h 00 · Soirée", "Luminosité 30 %, chaleur 45 %"], ["21:00 · Evening", "Brightness 30%, warmth 45%"]),
             (["08 h 00 · Journée", "Luminosité 62 %, chaleur 0 %"], ["08:00 · Daytime", "Brightness 62%, warmth 0%"])]) +
      note(("Les deux horaires sont désactivés au départ. Un clic sur la ligne change l'heure et les valeurs. Après une veille, seul le dernier horaire passé s'applique.", "Both schedules are off at first. Click a row to change the time and values. After sleep, only the latest passed schedule applies.")),
      ("Image et son", "Picture and sound"))

# 4 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("4", ("Résolutions", "Resolutions"))
d.add(title(("Résolutions", "Resolutions"), ("Taille, fréquence, rotation", "Size, refresh rate, rotation")) +
      shot("resolutions", ("La page « Résolutions ». Les blocs grisés ne sont pas encore disponibles.", "The “Resolutions” page. Greyed blocks are not available yet."), width="122mm") +
      text(["Chaque écran montre ses modes, celui en cours en premier ; quatre lignes sont visibles et les autres défilent. Un clic applique le mode. Sans réponse en 15 secondes, le précédent revient.",
            "La rotation concerne les écrans secondaires. La confirmation peut être désactivée pour elle seule. En cas de souci, Réglages Système ▸ Moniteurs permet aussi de rétablir l'orientation."],
           ["Each screen lists its modes, the current one first; four rows show and the rest scroll. A click applies the mode. Without an answer within 15 seconds, the previous one comes back.",
            "Rotation applies to secondary screens. Its confirmation can be turned off on its own. If something goes wrong, System Settings ▸ Displays can also restore the orientation."], tags=True),
      ("Résolutions", "Resolutions"))

# 5 -------------------------------------------------------------------------------------------------------------------------------
d.opener("5", ("Large + Portrait", "Wide + Portrait"),
         ("Un écran large et un portrait côte à côte : le curseur passe de l'un à l'autre à la bonne hauteur, et les fenêtres se rangent dans des zones.",
          "A wide screen and a portrait one side by side: the pointer crosses at the right height, and windows tidy into zones."),
         "pointer.jpg", ("Large + Portrait", "Wide + Portrait"))

d.add(title(("Passage du curseur", "Pointer crossing"), ("D'un écran à l'autre", "From one screen to the other")) +
      shot("wide", ("La page « Large + Portrait ». Les réglages montrés sont des exemples.", "The “Wide + Portrait” page. The settings shown are examples."), width="122mm") +
      text(["Faites glisser le portrait dans le dessin « taille physique » jusqu'à sa vraie hauteur sur le bureau. <b>Alignement physique</b> fait alors entrer le curseur à la même hauteur réelle. <b>Zones hors passage</b> : en haut et en bas du portrait, il rejoint le bord le plus proche du large.",
            "<b>Résistance au bord</b> demande une petite poussée, réglée par « Seuil », avant d'entrer sur le portrait. Elle ne s'applique pas pendant un glissement."],
           ["Drag the portrait screen in the “physical size” drawing to its real height on your desk. <b>Physical alignment</b> then makes the pointer enter at the same real height. <b>Outside the crossing</b>: at the top and bottom of the portrait, it slides to the nearest edge of the wide screen.",
            "<b>Edge resistance</b> asks for a small push, set by “Threshold”, before entering the portrait. It does not apply while dragging."], tags=True),
      ("Large + Portrait", "Wide + Portrait"))

overlay = lambda l: f'<div style="background:#6a6a74;border-radius:8px;padding:2mm;width:30mm"><img src="{IMG}/zones-{l}.png" style="width:100%;display:block"></div>'
d.add(title(("Zones et règles", "Zones and rules"), ("Ranger les fenêtres", "Tidying windows")) +
      bi2(f"<figure>{overlay('fr')}<figcaption>Les zones d'un portrait pendant un glissement.</figcaption></figure>", f"<figure>{overlay('en')}<figcaption>A portrait screen's zones during a drag.</figcaption></figure>") +
      text(["Choisissez une disposition de zones pour le portrait et une pour le large. Avec « Aimanter », glissez une fenêtre en maintenant <kbd>⇧</kbd> et lâchez-la sur la zone voulue.",
            "<kbd>⌃⌥→</kbd> envoie la fenêtre active sur l'écran suivant ; une fenêtre rangée prend la zone de même rang. D'autres outils de placement utilisent parfois ce raccourci.",
            "<b>Règles par application</b> : « Ajouter… » associe une appli ouverte à un écran et une zone, appliqués à son prochain lancement. Les règles se taisent dix secondes après un changement d'écrans, le temps que mDESK replace ses fenêtres."],
           ["Pick one zone layout for the portrait screen and one for the wide screen. With “Snap” on, drag a window while holding <kbd>⇧</kbd> and drop it on the zone you want.",
            "<kbd>⌃⌥→</kbd> sends the active window to the next screen; a tidied window takes the zone of the same rank. Other window tools sometimes use this shortcut.",
            "<b>Per-app rules</b>: “Add…” links a running app to a screen and a zone, applied the next time it launches. Rules stay quiet for ten seconds after screens change, so mDESK can restore its windows."], tags=True) +
      note(("Tout est désactivé au départ. <kbd>⌃⌥⎋</kbd> suspend l'ensemble.", "Everything is off at first. <kbd>⌃⌥⎋</kbd> pauses it all.")),
      ("Large + Portrait", "Wide + Portrait"))

# 6 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("6", ("Menus et Dock", "Menus and Dock"))
d.add(title(("Menus", "Menus"), ("Le menu sous son icône", "The menu under its icon")) +
      shot("menus", ("La page « Menus et Dock ».", "The “Menus and Dock” page."), width="122mm") +
      text(["Avec plusieurs écrans, macOS 27 peut afficher une icône de la barre de menus à un endroit et laisser sa fenêtre ailleurs : son menu s'ouvre alors loin d'elle. mSCREENS le détecte quand l'écran actif change ou au réveil, puis fait bouger brièvement la barre, ce qui remet les icônes à leur place.",
            "« Resynchroniser les menus », dans le panneau, le fait à la demande."],
           ["With several screens, macOS 27 can draw a menu bar icon in one place while its window stays elsewhere: its menu then opens far from it. mSCREENS detects this when the active screen changes or on wake, then moves the menu bar briefly, which puts the icons back.",
            "“Resync menus”, in the panel, does it on demand."], tags=True),
      ("Menus et Dock", "Menus and Dock"))

d.add(title(("Dock et barre de menus", "Dock and menu bar"), ("Chacun à sa place", "Everything in its place")) +
      cards([("Verrou du Dock", "macOS déplace le Dock quand le curseur pousse contre le bas d'un autre écran. Verrouillé, le curseur est retenu à trois points de ce bord, sauf si un écran voisin le prolonge. ⌥ peut autoriser le déplacement.", "Dock lock", "macOS moves the Dock when the pointer pushes against the bottom of another screen. When locked, the pointer is held three points from that edge, unless a neighbouring screen continues it. ⌥ can be allowed to move it."),
             ("Infobulles bloquées", "Une infobulle restée affichée alors que le curseur est ailleurs depuis 8 secondes est signalée. Elle ne se ferme qu'en relançant son appli : « Relancer » la quitte puis la rouvre, sans la forcer.", "Stuck tooltips", "A tooltip still on screen after the pointer has been elsewhere for 8 seconds is reported. It only closes when its app is relaunched: “Relaunch” quits and reopens it, without forcing."),
             ("Icônes masquées", "Faute de place, macOS empile des icônes hors de vue, surtout sur un portrait. Leur nombre apparaît dans la page et le panneau.", "Hidden icons", "With too little room, macOS stacks icons out of sight, mostly on a portrait screen. Their number shows on the page and in the panel."),
             ("Raccourci ⌃⌥M", "La liste des icônes masquées s'ouvre sous l'icône de mSCREENS ; un choix ouvre le menu de l'appli, si macOS le permet.", "⌃⌥M shortcut", "The list of hidden icons opens under the mSCREENS icon; picking one opens that app's menu, if macOS allows it.")]) +
      note(("Verrou, signalement et raccourci sont désactivés au départ. L'autorisation de contrôler le Mac est nécessaire pour le verrou et les icônes masquées.", "Lock, report and shortcut are off at first. The permission to control the Mac is needed for the lock and the hidden icons.")),
      ("Menus et Dock", "Menus and Dock"))

# 7 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("7", ("Profils", "Profiles"))
d.add(title(("Profils", "Profiles"), ("Un réglage complet d'un geste", "A whole setup in one move")) +
      shot("profiles", ("Les profils enregistrés et le contenu de celui qui est choisi.", "Saved profiles and the contents of the selected one."), width="122mm") +
      text(["« Enregistrer l'état actuel » garde la disposition, l'écran principal, les résolutions et la rotation, la luminosité, le contraste, le volume, les entrées, les zones, le curseur et le verrou du Dock. Un profil peut s'appliquer seul au branchement de ses écrans ; un seul profil automatique par ensemble d'écrans.",
            "Les fenêtres et les icônes du bureau ne sont pas mémorisées : c'est le rôle de mDESK."],
           ["“Save the current state” keeps the arrangement, main screen, resolutions and rotation, brightness, contrast, volume, inputs, zones, pointer settings and the Dock lock. A profile can apply itself when its screens connect; one automatic profile per set of screens.",
            "Windows and desktop icons are not stored: that is mDESK's job."], tags=True),
      ("Profils", "Profiles"))

# 8 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("8", ("Service et panneau", "Service and panel"))
d.add(title(("Service et panneau", "Service and panel"), ("Toujours à portée", "Always at hand")) +
      shot_side("panneau",
                "<h4 style='margin-top:0'>Le panneau</h4><p>Clic sur l'icône : curseurs par écran, profils, correction des menus, suspension. Clic droit : un menu court.</p><h4>Présence</h4><p>Barre de menus, Dock, les deux ou aucune icône. Sans icône, relancer mSCREENS rouvre la fenêtre.</p><h4>Service</h4><p>Lancement à l'ouverture de session, relance après un plantage. Fermer la fenêtre ne quitte pas.</p><h4>Tout suspendre</h4><p><kbd>⌃⌥⎋</kbd> arrête corrections, touches, horaires et effets logiciels.</p><h4>Mises à jour</h4><p>Recherche quotidienne sur GitHub, installation automatique facultative, et un bouton pour chercher à la main.</p>",
                "<h4 style='margin-top:0'>The panel</h4><p>Click the icon: sliders per screen, profiles, menu correction, pause. Right-click: a short menu.</p><h4>Presence</h4><p>Menu bar, Dock, both or no icon. With no icon, launching mSCREENS again opens the window.</p><h4>Service</h4><p>Starts at login, relaunched after a crash. Closing the window does not quit.</p><h4>Pause everything</h4><p><kbd>⌃⌥⎋</kbd> stops corrections, keys, schedules and software effects.</p><h4>Updates</h4><p>Daily check on GitHub, optional automatic installation, and a button to check by hand.</p>", width="52mm"),
      ("Service", "Service"))

# 9 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("9", ("Dépannage et limites", "Troubleshooting and limits"))
d.add(title(("Dépannage", "Troubleshooting"), ("Les cas connus", "Known cases")) +
      table((["Constat", "Que faire"], ["What you see", "What to do"]),
            [(["« DDC à vérifier »", "Activez DDC/CI dans le menu de l'écran, essayez un autre câble ou un autre port. La luminosité reste réglable en logiciel."], ["“Check DDC”", "Turn on DDC/CI in the screen's menu, try another cable or port. Brightness still works in software."]),
             (["Touches sans effet", "Vérifiez l'autorisation de contrôler le Mac et que l'interrupteur est activé."], ["Keys do nothing", "Check the permission to control the Mac and that the switch is on."]),
             (["Menu toujours décalé", "Lancez « Resynchroniser les menus »."], ["Menu still misplaced", "Run “Resync menus”."]),
             (["Curseur gênant", "Suspendez le service (<kbd>⌃⌥⎋</kbd>) ou coupez les trois réglages du passage."], ["Pointer gets in the way", "Pause the service (<kbd>⌃⌥⎋</kbd>) or turn the three crossing settings off."]),
             (["Fenêtre hors zone", "Vérifiez le contrôle du Mac et maintenez <kbd>⇧</kbd> jusqu'au lâcher."], ["Window misses the zone", "Check control of the Mac and hold <kbd>⇧</kbd> until you drop."]),
             (["Le Dock bouge encore", "Vérifiez le contrôle du Mac, et que ⌥ n'est pas enfoncée."], ["The Dock still moves", "Check control of the Mac, and that ⌥ is not held."]),
             (["Couleurs étranges", "Suspendez le service (<kbd>⌃⌥⎋</kbd>) ou remettez la chaleur à 0."], ["Odd colours", "Pause the service (<kbd>⌃⌥⎋</kbd>) or set warmth back to 0."])]) +
      h3(("Pas encore là", "Not there yet")) +
      text("Modes HiDPI supplémentaires, écrans virtuels, extinction d'un écran.",
           "Extra HiDPI modes, virtual screens, switching a screen off."),
      ("Dépannage", "Troubleshooting"))

d.chapter("10", ("Licence et soutien", "License and support"))
d.add(title(("Licence", "License"), ("Libre et gratuit", "Free and open source")) +
      identity("mSCREENS fait partie du DESKTOP MAC TOOLKIT. Il est gratuit, sous licence MIT, fourni en l'état, sans garantie.",
               "mSCREENS is part of the DESKTOP MAC TOOLKIT. It is free, under the MIT license, provided as is, without warranty.") +
      text("Si l'appli vous est utile, vous pouvez soutenir le projet : github.com/sponsors/starbudweiser. C'est facultatif et aucune fonction n'en dépend.",
           "If the app is useful to you, you can support the project: github.com/sponsors/starbudweiser. It is optional and no feature depends on it.") +
      stats([("7", ("pages dans la fenêtre", "pages in the window")), ("4", ("langues", "languages")), ("15<small> s</small>", ("avant le retour automatique", "before the automatic revert")), ("38", ("tests automatiques", "automated tests"))]),
      ("Licence", "License"))
