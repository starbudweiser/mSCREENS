"""mSCREENS, document « Interface » (FR | EN) : principes, couleurs, mesures et chaque écran de l'appli."""
from socle_pdf import *

d = Doc("interface", ("Interface", "Interface"), "cover-interface.jpg")
d.cover(("Le dossier d'interface : principes, couleurs, mesures et chaque écran de l'application.",
         "The interface file: principles, colours, measures and every screen of the app."))
d.toc()

# 1 -------------------------------------------------------------------------------------------------------------------------------
d.opener("1", ("Principes et couleurs", "Principles and colours"),
         ("Des surfaces mates, sans verre ni dégradé, aux couleurs du design system Socle : un sombre commun et un clair sable.",
          "Matte surfaces, no glass and no gradient, in the colours of the Socle design system: a shared dark and a sand light theme."),
         "cover-interface.jpg", ("Principes", "Principles"))

d.add(title(("Principes", "Principles"), ("Flat Mat", "Flat Mat")) +
      text(["Des surfaces mates, sans verre ni dégradé : fond, cartes à bord d'un point, contrôles sur un gris relevé. La couleur sert à désigner : un point par écran, le vert pour ce qui fonctionne, l'orange pour ce qui est à vérifier, le bleu pour l'action principale.",
            "L'application copie une maquette validée avant le code. Les couleurs viennent du design system Socle."],
           ["Matte surfaces, no glass and no gradient: background, cards with a one-point border, controls on a raised grey. Colour identifies things: one dot per screen, green for what works, orange for what needs checking, blue for the main action.",
            "The app copies a mock-up approved before any code. Colours come from the Socle design system."], tags=True) +
      table((["Mesure", "Valeur"], ["Measure", "Value"]),
            [(["Fenêtre", "1100 × 740 points"], ["Window", "1100 × 740 points"]),
             (["Barre du haut · barre latérale", "49 · 196 points"], ["Top bar · sidebar", "49 · 196 points"]),
             (["Rayon des cartes · des contrôles", "12 · 8 points"], ["Card · control radius", "12 · 8 points"]),
             (["Marge de page · écart", "14 · 12 points"], ["Page margin · gap", "14 · 12 points"]),
             (["Police", "San Francisco, 13 points ; titres de page 19 points"], ["Typeface", "San Francisco, 13 points; page titles 19 points"])]),
      ("Principes", "Principles"))

colors = [("Fond", "Background", "#131316", "#ece3d0"), ("Carte", "Card", "#1c1c1f", "#f7f1e3"), ("Contrôle", "Control", "#2c2c31", "#e1d6bd"),
          ("Texte", "Text", "#f5f5f7", "#2b2619"), ("Action", "Action", "#0a84ff", "#0369a1"), ("Actif", "Working", "#30d158", "#34c759"),
          ("À vérifier", "Check", "#ff9f0a", "#764b06"), ("Marque « m »", "Brand “m”", "#f08a52", "#c4531e")]
LIGHT_INK = {"#131316", "#1c1c1f", "#2c2c31", "#2b2619", "#0a84ff", "#0369a1", "#764b06", "#c4531e"}


def swatches(i):
    def one(c, mode):
        ink = "#fff" if c in LIGHT_INK else "#1d1d1f"
        return f'<div class="sw" style="background:{c};color:{ink}"><b>{mode}</b>{c}</div>'
    cells = "".join(f'<div><div style="font-weight:700;font-size:10pt;margin:4px 0 2px">{c[i]}</div><div class="grid2">{one(c[2], ("Sombre", "Dark")[i])}{one(c[3], ("Clair", "Light")[i])}</div></div>' for c in colors)
    return f'<div class="grid2" style="gap:4px 14px">{cells}</div>'


d.add(title(("Couleurs", "Colours"), ("Deux thèmes", "Two themes")) + bi2(swatches(0), swatches(1)) +
      note(("Le thème suit celui de macOS ; en clair, c'est le sable. La barre du haut et la barre latérale y prennent la surface claire de la carte, et l'action passe au bleu <code>#0369a1</code>.",
            "The theme follows macOS; the light one is sand. There, the top bar and the sidebar take the card's light surface, and the action turns <code>#0369a1</code> blue.")),
      ("Couleurs", "Colours"))

# 2 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("2", ("Les sept pages", "The seven pages"))
d.add(title(("Charpente", "Frame"), ("Une fenêtre, sept pages", "One window, seven pages")) +
      shot_marked("disposition", [(18.6, 3.3), (15.8, 42.4), (89, 10.5), (52.7, 29.7), (36.4, 87.5), (14.5, 96.6)],
                  [("Boutons de la fenêtre et nom, sur le même axe ; à droite, l'état du service.", "Window buttons and name on one axis; service state on the right."),
                   ("Barre latérale : sept pages.", "Sidebar: seven pages."),
                   ("Action principale de la page.", "The page's main action."),
                   ("Écrans à l'échelle et passage du curseur.", "Screens to scale and pointer crossing."),
                   ("Une carte par écran, avec sa couleur.", "One card per screen, in its colour."),
                   ("Profil en cours.", "Current profile.")]),
      ("Charpente", "Frame"))

d.add(title(("Image et son", "Picture and sound"), ("Curseurs et pastilles", "Sliders and pills")) +
      shot_marked("image", [(58.5, 16.6), (28.5, 24.3), (51.5, 43.5), (90.9, 56.6), (90.9, 80.7)],
                  [("État DDC réel de l'écran.", "The screen's real DDC state."),
                   ("Curseur : piste de 6 points, poignée de 14, valeur à droite.", "Slider: 6-point track, 14-point knob, value on the right."),
                   ("Entrées vidéo ; celle en cours en bleu.", "Video inputs; the current one in blue."),
                   ("Interrupteurs de synchronisation.", "Syncing switches."),
                   ("Horaires : un clic sur la ligne ouvre ses réglages.", "Schedules: click a row to edit it.")]),
      ("Image et son", "Picture and sound"))

d.add(title(("Résolutions", "Resolutions"), ("Tableaux et pastilles", "Tables and pills")) +
      shot_marked("resolutions", [(55.2, 16.6), (55.7, 23.8), (42.3, 47.3), (90.4, 43.4), (90.4, 61.9)],
                  [("Un tableau par écran, quatre lignes visibles.", "One table per screen, four visible rows."),
                   ("Mode en cours sur fond relevé.", "Current mode on a raised background."),
                   ("Orientation en pastilles.", "Orientation as pills."),
                   ("HiDPI : à venir.", "HiDPI: coming soon."),
                   ("Écrans virtuels et extinction : à venir.", "Virtual screens and switching off: coming soon.")]),
      ("Résolutions", "Resolutions"))

d.add(title(("Large + Portrait", "Wide + Portrait"), ("Dessin, vignettes, règles", "Drawing, thumbnails, rules")) +
      shot_marked("wide", [(34.5, 22.3), (51.4, 47.2), (86.4, 25.3), (90.9, 43.2), (31.8, 84.2)],
                  [("Écrans à leur taille réelle ; le portrait se glisse de haut en bas.", "Screens at their real size; the portrait drags up and down."),
                   ("Interrupteurs du passage et seuil.", "Crossing switches and threshold."),
                   ("Zones du portrait ; la choisie entourée de bleu.", "Portrait zones; the chosen one outlined in blue."),
                   ("Zones du large.", "Wide zones."),
                   ("Règles par application et bouton « Ajouter… ».", "Per-app rules and the “Add…” button.")]),
      ("Large + Portrait", "Wide + Portrait"))

d.add(title(("Menus et Dock", "Menus and Dock"), ("Quatre cartes", "Four cards")) +
      shot_marked("menus", [(45, 16.6), (83.4, 16.6), (50, 41.7), (90.9, 41.7)],
                  [("Menus mal placés : surveillance et correction.", "Misplaced menus: watching and correction."),
                   ("Infobulles bloquées, avec « Relancer ».", "Stuck tooltips, with “Relaunch”."),
                   ("Verrou du Dock et touche ⌥.", "Dock lock and the ⌥ key."),
                   ("Icônes masquées et raccourci ⌃⌥M.", "Hidden icons and the ⌃⌥M shortcut.")]),
      ("Menus et Dock", "Menus and Dock"))

d.add(title(("Profils", "Profiles"), ("Listes et états", "Lists and states")) +
      shot("profiles", ("Profils : tableau, contenu, note sur mDESK.", "Profiles: table, contents, mDESK note."), width="96mm") +
      shot("service", ("Service, présence, autorisations, mises à jour.", "Service, presence, permissions, updates."), width="96mm"),
      ("Profils et service", "Profiles and service"))

# 3 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("3", ("Icône réduite et À propos", "Reduced icon and About"))
d.add(title(("Icône réduite", "Reduced to icon"), ("Panneau, indicateur", "Panel, indicator")) +
      shot_side("panneau",
                "Icône monochrome dans la barre de menus. Le panneau fait 320 points et s'ouvre sous l'icône, sur l'écran où l'on clique. Aucune infobulle sur l'icône : macOS 27 peut la laisser affichée.",
                "Monochrome menu bar icon. The panel is 320 points wide and opens under the icon, on the screen you click. No tooltip on the icon: macOS 27 can leave it stuck.", width="56mm") +
      fig((img(lang_file("indicateur", "fr")), img(lang_file("indicateur", "en"))), ("L'indicateur à l'écran.", "The on-screen indicator."), width="56mm"),
      ("Icône réduite", "Icon"))

d.add(title(("À propos", "About"), ("Fenêtre modèle de Socle", "Socle's model window")) +
      shot_side("a-propos",
                "La fenêtre « À propos » suit le modèle de Socle : version, collection, auteurs, licence et le lien « Soutenir le projet ».",
                "The “About” window follows Socle's model: version, collection, authors, license and the “Support the project” link.", width="62mm"),
      ("À propos", "About"))
