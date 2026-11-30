"""mSCREENS : documentation (FR | EN), le guide d'utilisation."""
from lib import *


def shot(name, theme="sombre"):
    return (img(f"../img/{name}-{theme}-fr.png"), img(f"../img/{name}-{theme}-en.png"))


def side(name, fr, en, width="46mm", theme="sombre"):
    def one(l, t):
        return f'<div style="display:flex;gap:6mm;align-items:flex-start"><img src="../img/{name}-{theme}-{l}.png" style="width:{width}"><div style="flex:1">{t}</div></div>'
    return bi2(one("fr", fr), one("en", en))


d = Doc("documentation", "Documentation", ("Documentation", "Documentation"), "../img/cover-doc.jpg")
d.cover(("Le guide d'utilisation : disposer ses écrans, régler l'image et le son, remettre les menus à leur place, enregistrer des profils.",
         "The user guide: arrange your screens, set picture and sound, put menus back where they belong, save profiles."))
d.toc([("1", ("Prise en main", "Getting started"), "3"), ("2", ("Disposition", "Arrangement"), "5"), ("3", ("Image et son", "Picture and sound"), "6"),
       ("4", ("Menus", "Menus"), "10"), ("5", ("Profils", "Profiles"), "11"), ("6", ("Service et panneau", "Service and panel"), "12"), ("7", ("Dépannage et limites", "Troubleshooting and limits"), "13")])

d.opener("1", ("Prise en main", "Getting started"),
         ("mSCREENS s'adresse à qui travaille avec plusieurs écrans sur un Mac, par exemple un écran large et un écran en portrait.",
          "mSCREENS is for people who work with several screens on a Mac, for instance a wide screen and a portrait one."),
         "../img/spot-arrange-tall.jpg", ("Démarrer", "Start"))

d.add(title(("Installation", "Installation"), ("En quatre étapes", "In four steps")) +
      cards([("1 · Télécharger", "Prenez le fichier <code>.zip</code> de la dernière version sur GitHub, page « Releases ».", "1 · Download", "Take the latest <code>.zip</code> from the GitHub “Releases” page."),
             ("2 · Installer", "Décompressez, puis glissez <b>mSCREENS.app</b> dans Applications.", "2 · Install", "Unzip, then drag <b>mSCREENS.app</b> into Applications."),
             ("3 · Autoriser", "Dans la page Service, ouvrez les réglages pour l'autorisation Accessibilité.", "3 · Allow", "On the Service page, open Settings and grant the Accessibility permission."),
             ("4 · Lancer au démarrage", "Activez « Lancer à l'ouverture de session » si vous voulez que mSCREENS soit toujours là.", "4 · Start at login", "Turn on “Start at login” to have mSCREENS always running.")]) +
      table((["Il vous faut", "Détail"], ["You need", "Detail"]),
            [(["Un Mac", "macOS 14 ou plus récent. Testé sur Apple Silicon avec macOS 27"], ["A Mac", "macOS 14 or later. Tested on Apple Silicon with macOS 27"]),
             (["Accessibilité", "Pour mesurer les menus décalés et pour les touches du clavier"], ["Accessibility", "To measure misplaced menus and to use the keyboard keys"]),
             (["Surveillance de la saisie", "Peut être demandée par macOS pour les touches"], ["Input Monitoring", "macOS may ask for it for the keys"]),
             (["Langues", "Français, anglais, espagnol, italien, selon la langue du Mac"], ["Languages", "French, English, Spanish, Italian, following the Mac's language"])]),
      ("Démarrer", "Start"))

d.add(title(("Disposition", "Arrangement"), ("Placer les écrans", "Placing the screens")) +
      fig(shot("disposition"), ("Les écrans à l'échelle ; la barre verte marque le passage du curseur.", "Screens to scale; the green bar marks where the pointer crosses."), width="108mm") +
      text(["Glissez un écran : il se colle au bord de son voisin et s'aimante aux bords et au centre. « Modifier » permet de saisir sa position ou d'en faire l'écran principal. « Calibrer » corrige les dimensions réelles si l'écran en annonce de fausses.",
            "« Appliquer » change la disposition, puis demande confirmation. Sans réponse en 15 secondes, la précédente revient."],
           ["Drag a screen: it sticks to its neighbour's edge and snaps to edges and centre. “Edit” lets you type its position or make it the main screen. “Calibrate” fixes the physical size when a screen reports a wrong one.",
            "“Apply” changes the arrangement, then asks you to confirm. Without an answer within 15 seconds, the previous one comes back."], tags=True),
      ("Disposition", "Arrangement"))

d.opener("3", ("Image et son", "Picture and sound"),
         ("Les réglages de l'écran sans toucher à ses boutons. Quand un écran répond au protocole DDC/CI, mSCREENS agit sur son matériel ; sinon il passe en logiciel.",
          "Screen settings without touching its buttons. When a screen answers the DDC/CI protocol, mSCREENS drives its hardware; otherwise it works in software."),
         "../img/spot-light-tall.jpg", ("Image et son", "Picture and sound"), right=True)

d.add(title(("Réglages", "Settings"), ("Un cadre par écran", "One card per screen")) +
      fig(shot("image"), ("Ici le premier écran répond en DDC, le second non.", "Here the first screen answers over DDC, the second does not."), width="104mm") +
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

card = lambda l: f'<img src="../img/indicateur-sombre-{l}.png" style="width:60mm;margin:4px 0 8px">'
d.add(title(("Clavier et horaires", "Keys and schedules"), ("Agir sans ouvrir la fenêtre", "Acting without the window")) +
      text(["<b>Touches du clavier</b> (à activer). La luminosité agit sur l'écran externe où se trouve le curseur ; l'écran intégré reste géré par macOS. Le volume n'agit sur l'écran que si la sortie audio du Mac ne se règle pas, par exemple un son envoyé à l'écran. ⇧⌥ donne des pas plus fins.",
            "<b>Indicateur</b> : une petite carte en bas de l'écran réglé, pendant 1,5 seconde, pour les touches et les horaires."],
           ["<b>Keyboard keys</b> (off at first). Brightness acts on the external screen under the pointer; a built-in screen stays with macOS. Volume acts on the screen only when the Mac's audio output cannot be adjusted, for instance sound sent to the screen. ⇧⌥ gives finer steps.",
            "<b>Indicator</b>: a small card at the bottom of the adjusted screen, for 1.5 seconds, for keys and schedules."], tags=True) +
      bi2(card("fr"), card("en")) +
      table((["Horaire proposé", "Réglage"], ["Suggested schedule", "Setting"]),
            [(["21 h 00 · Soirée", "Luminosité 30 %, chaleur 45 %"], ["21:00 · Evening", "Brightness 30%, warmth 45%"]),
             (["08 h 00 · Journée", "Luminosité 62 %, chaleur 0 %"], ["08:00 · Daytime", "Brightness 62%, warmth 0%"])]) +
      note(("Les deux horaires sont désactivés au départ. Un clic sur la ligne change l'heure et les valeurs. Après une veille, seul le dernier horaire passé s'applique.", "Both schedules are off at first. Click a row to change the time and values. After sleep, only the latest passed schedule applies.")),
      ("Image et son", "Picture and sound"))

d.add(title(("Menus", "Menus"), ("Le menu sous son icône", "The menu under its icon")) +
      fig(shot("menus"), ("La page « Menus et Dock ».", "The “Menus and Dock” page."), width="96mm") +
      text(["Avec plusieurs écrans, macOS 27 peut afficher une icône de la barre de menus à un endroit et laisser sa fenêtre ailleurs : son menu s'ouvre alors loin d'elle. mSCREENS le détecte quand l'écran actif change ou au réveil, puis fait bouger brièvement la barre, ce qui remet les icônes à leur place.",
            "« Resynchroniser les menus », dans le panneau, le fait à la demande. Une infobulle restée affichée par une autre appli ne peut pas être fermée de l'extérieur : relancez cette appli."],
           ["With several screens, macOS 27 can draw a menu bar icon in one place while its window stays elsewhere: its menu then opens far from it. mSCREENS detects this when the active screen changes or on wake, then moves the menu bar briefly, which puts the icons back.",
            "“Resync menus”, in the panel, does it on demand. A tooltip left on screen by another app cannot be closed from outside: relaunch that app."], tags=True),
      ("Menus", "Menus"))

d.add(title(("Profils", "Profiles"), ("Un réglage complet d'un geste", "A whole setup in one move")) +
      fig(shot("profiles"), ("Les profils enregistrés et le contenu de celui qui est choisi.", "Saved profiles and the contents of the selected one."), width="100mm") +
      text(["« Enregistrer l'état actuel » garde la disposition, l'écran principal, la luminosité, le contraste, le volume et les entrées. Un profil peut s'appliquer seul au branchement de ses écrans ; un seul profil automatique par ensemble d'écrans.",
            "Les fenêtres et les icônes du bureau ne sont pas mémorisées : c'est le rôle de mDESK."],
           ["“Save the current state” keeps the arrangement, main screen, brightness, contrast, volume and inputs. A profile can apply itself when its screens connect; one automatic profile per set of screens.",
            "Windows and desktop icons are not stored: that is mDESK's job."], tags=True),
      ("Profils", "Profiles"))

d.add(title(("Service et panneau", "Service and panel"), ("Toujours à portée", "Always at hand")) +
      side("panneau",
           "<h4 style='margin-top:0'>Le panneau</h4><p>Clic sur l'icône : curseurs par écran, profils, correction des menus, suspension. Clic droit : un menu court.</p><h4>Présence</h4><p>Barre de menus, Dock, les deux ou aucune icône. Sans icône, relancer mSCREENS rouvre la fenêtre.</p><h4>Service</h4><p>Lancement à l'ouverture de session, relance après un plantage. Fermer la fenêtre ne quitte pas.</p><h4>Tout suspendre</h4><p><kbd>⌃⌥⎋</kbd> arrête corrections, touches, horaires et effets logiciels.</p><h4>Mises à jour</h4><p>Recherche quotidienne sur GitHub, installation automatique facultative. Le dépôt est privé : le Mac doit y avoir accès.</p>",
           "<h4 style='margin-top:0'>The panel</h4><p>Click the icon: sliders per screen, profiles, menu correction, pause. Right-click: a short menu.</p><h4>Presence</h4><p>Menu bar, Dock, both or no icon. With no icon, launching mSCREENS again opens the window.</p><h4>Service</h4><p>Starts at login, relaunched after a crash. Closing the window does not quit.</p><h4>Pause everything</h4><p><kbd>⌃⌥⎋</kbd> stops corrections, keys, schedules and software effects.</p><h4>Updates</h4><p>Daily check on GitHub, optional automatic installation. The repository is private: the Mac needs access to it.</p>", width="52mm"),
      ("Service", "Service"))

d.add(title(("Dépannage", "Troubleshooting"), ("Les cas connus", "Known cases")) +
      table((["Constat", "Que faire"], ["What you see", "What to do"]),
            [(["« DDC à vérifier »", "Activez DDC/CI dans le menu de l'écran, essayez un autre câble ou un autre port. La luminosité reste réglable en logiciel."], ["“Check DDC”", "Turn on DDC/CI in the screen's menu, try another cable or port. Brightness still works in software."]),
             (["Touches sans effet", "Vérifiez l'autorisation Accessibilité et que l'interrupteur est activé."], ["Keys do nothing", "Check the Accessibility permission and that the switch is on."]),
             (["Menu toujours décalé", "Lancez « Resynchroniser les menus »."], ["Menu still misplaced", "Run “Resync menus”."]),
             (["Couleurs étranges", "Suspendez le service (<kbd>⌃⌥⎋</kbd>) ou remettez la chaleur à 0."], ["Odd colours", "Pause the service (<kbd>⌃⌥⎋</kbd>) or set warmth back to 0."])]) +
      h3(("Pas encore là", "Not there yet")) +
      text("Alignement physique du curseur et zones de fenêtres pour le duo large et portrait, verrou du Dock, résolutions et rotation, écrans virtuels.",
           "Physical pointer alignment and window zones for wide plus portrait setups, Dock lock, resolutions and rotation, virtual screens.") +
      note(("mSCREENS est gratuit, sous licence MIT, fourni en l'état. Vous pouvez soutenir le projet : github.com/sponsors/starbudweiser.", "mSCREENS is free, under the MIT license, provided as is. You can support the project: github.com/sponsors/starbudweiser.")),
      ("Dépannage", "Troubleshooting"))

if __name__ == "__main__":
    import os
    print(d.to_pdf(os.path.join(HERE, "..", "pdf")))
