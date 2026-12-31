"""mSCREENS, document « Présentation » (FR | EN)."""
from socle_pdf import *

d = Doc("presentation", ("Présentation", "Overview"), "cover-presentation.jpg")
d.cover(("Placer plusieurs écrans, régler leur image et leur son et passer d'un large à un portrait, depuis le Mac.",
         "Arrange several screens, set their picture and sound and move between a wide and a portrait one, from the Mac."))
d.toc(art="toc-presentation.jpg")

# 1 -------------------------------------------------------------------------------------------------------------------------------
d.opener("1", ("Pourquoi mSCREENS", "Why mSCREENS"),
         ("Avec un écran large et un second en portrait, les réglages sont éparpillés entre macOS et les boutons des moniteurs. mSCREENS les réunit dans une fenêtre et dans la barre de menus.",
          "With a wide screen and a second one in portrait, settings are split between macOS and the buttons on the monitors. mSCREENS gathers them in one window and in the menu bar."),
         "start.jpg", ("Présentation", "Overview"))

d.add(title(("Présentation", "Overview"), ("Ce que fait mSCREENS", "What mSCREENS does")) +
      cards([("Disposer les écrans", "Les écrans sont dessinés à l'échelle et se déplacent à la souris. Une disposition non confirmée est annulée au bout de 15 secondes.",
              "Arrange the screens", "Screens are drawn to scale and move with the mouse. An arrangement you do not confirm is reverted after 15 seconds."),
             ("Régler l'image et le son", "Luminosité, contraste, volume et entrée vidéo par DDC/CI. Un écran qui ne répond pas passe en luminosité logicielle.",
              "Set picture and sound", "Brightness, contrast, volume and video input over DDC/CI. A screen that does not answer falls back to software brightness."),
             ("Passer d'un large à un portrait", "Le curseur entre à la même hauteur réelle et les fenêtres se rangent dans des zones avec ⇧ ou ⌃⌥→.",
              "Cross from wide to portrait", "The pointer enters at the same real height and windows tidy into zones with ⇧ or ⌃⌥→."),
             ("Tout garder dans des profils", "Un profil reprend la disposition, les résolutions, l'image, le son et les zones. Il peut s'appliquer au branchement de ses écrans.",
              "Keep it all in profiles", "A profile holds the arrangement, resolutions, picture, sound and zones. It can apply itself when its screens connect.")]),
      ("Présentation", "Overview"))

d.add(title(("Fenêtre", "Window"), ("La disposition", "The arrangement")) +
      shot("disposition", ("Les écrans à l'échelle, avec le passage du curseur en vert. La barre latérale donne accès aux sept pages.",
                           "Screens to scale, with the pointer crossing in green. The sidebar opens the seven pages.")),
      ("Présentation", "Overview"))

d.add(title(("Image et son", "Picture and sound"), ("Un cadre par écran", "One card per screen")) +
      shot("image", ("Ici le premier écran répond en DDC et le second non.", "Here the first screen answers over DDC and the second does not.")),
      ("Présentation", "Overview"))

# 2 -------------------------------------------------------------------------------------------------------------------------------
d.opener("2", ("Comment ça marche", "How it works"),
         ("On place les écrans, on règle, puis on enregistre un profil.",
          "Place the screens, adjust them, then save a profile."),
         "pointer.jpg", ("Fonctionnement", "How it works"), right=True)

d.add(title(("Fonctionnement", "How it works"), ("En quatre étapes", "In four steps")) +
      steps([("<b>Placer.</b> Sur la page Disposition, glissez les écrans, choisissez le principal, puis « Appliquer » et confirmez.",
              "<b>Place.</b> On the Arrangement page, drag the screens, choose the main one, then “Apply” and confirm."),
             ("<b>Régler.</b> Ajustez l'image, le son, la résolution et la rotation de chaque écran.",
              "<b>Adjust.</b> Set picture, sound, resolution and rotation for each screen."),
             ("<b>Activer les aides.</b> Passage du curseur, zones de fenêtres, verrou du Dock et touches du clavier sont désactivés tant que vous ne les allumez pas.",
              "<b>Turn on the helpers.</b> Pointer crossing, window zones, the Dock lock and keyboard keys stay off until you switch them on."),
             ("<b>Enregistrer.</b> « Enregistrer l'état actuel » crée un profil, à appliquer d'un clic depuis le panneau.",
              "<b>Save.</b> “Save the current state” creates a profile you can apply with one click from the panel.")]) +
      note(("<kbd>⌃⌥⎋</kbd> suspend les corrections, les touches, les horaires et les effets logiciels.",
            "<kbd>⌃⌥⎋</kbd> pauses corrections, keys, schedules and software effects.")),
      ("Fonctionnement", "How it works"))

d.add(title(("Large + Portrait", "Wide + Portrait"), ("Curseur et fenêtres", "Pointer and windows")) +
      shot("wide", ("La page « Large + Portrait » : hauteur réelle des écrans, zones de chacun et règles par application.",
                    "The “Wide + Portrait” page: real screen height, zones for each and per-app rules.")),
      ("Fonctionnement", "How it works"))

# 3 -------------------------------------------------------------------------------------------------------------------------------
d.opener("3", ("En bref", "At a glance"),
         ("La fiche technique et les limites connues.",
          "The specifications and the known limits."),
         "light.jpg", ("En bref", "At a glance"))

d.add(title(("En bref", "At a glance"), ("Fiche technique", "Facts and limits")) +
      table((["Sujet", "Détail"], ["Topic", "Detail"]),
            [(["Version", "1.4.4 · licence MIT"], ["Version", "1.4.4 · MIT license"]),
             (["Système", "macOS 14 ou plus. Essayée sur Apple Silicon avec macOS 27"], ["System", "macOS 14 or later. Tried on Apple Silicon with macOS 27"]),
             (["Langues", "français, anglais, espagnol, italien"], ["Languages", "French, English, Spanish, Italian"]),
             (["Autorisation", "Contrôle du Mac, pour les menus, le Dock, les zones et les touches"], ["Permission", "Control of the Mac, for menus, Dock, zones and keys"]),
             (["Apparence", "sombre ou clair sable, selon macOS"], ["Appearance", "dark or sand light, following macOS"])]) +
      h3(("À savoir", "Good to know")) +
      bullets([("Les réglages matériels dépendent de l'écran et du câble : sur la machine d'essai, un écran sur deux répond en DDC.", "Hardware settings depend on the screen and cable: on the test machine, one screen out of two answers over DDC."),
               ("Les modes HiDPI supplémentaires, les écrans virtuels et l'extinction d'un écran ne sont pas encore là.", "Extra HiDPI modes, virtual screens and switching a screen off are not there yet."),
               ("Plusieurs fonctions restent à essayer en conditions réelles, dont le changement d'entrée vidéo et les touches du clavier.", "Several features still need testing in real use, including video input switching and keyboard keys."),
               ("Les fenêtres et les icônes du bureau ne sont pas mémorisées : c'est le rôle de mDESK.", "Windows and desktop icons are not stored: that is what mDESK does.")]),
      ("En bref", "At a glance"))

d.chapter("4", ("Licence et soutien", "License and support"))
d.add(title(("Licence et soutien", "License and support"), ("Libre et gratuit", "Free and open source")) +
      identity("mSCREENS fait partie du DESKTOP MAC TOOLKIT.", "mSCREENS is part of the DESKTOP MAC TOOLKIT.") +
      text(["mSCREENS est publié sous <b>licence MIT</b>, en l'état et sans garantie. Le code source est sur <b>github.com/starbudweiser/mSCREENS</b>."],
           ["mSCREENS is released under the <b>MIT license</b>, as is and without warranty. Source code is at <b>github.com/starbudweiser/mSCREENS</b>."], tags=True) +
      note(("<b>Soutenir le projet</b> : c'est facultatif et aucune fonction n'en dépend. github.com/sponsors/starbudweiser",
            "<b>Support the project</b>: it is optional and no feature depends on it. github.com/sponsors/starbudweiser")) +
      stats([("7", ("pages dans la fenêtre", "pages in the window")), ("4", ("langues", "languages")), ("15<small> s</small>", ("avant le retour automatique", "before the automatic revert")), ("1.4.4", ("version décrite ici", "version described here"))]),
      ("Licence", "License"))
