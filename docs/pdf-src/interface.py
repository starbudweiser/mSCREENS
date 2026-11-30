"""mSCREENS : dossier d'interface (FR | EN)."""
from lib import *


def pair(name, cap, width="112mm"):
    """La même vue en français à gauche (sombre) et en anglais à droite (sombre)."""
    return fig((img(f"../img/{name}-sombre-fr.png"), img(f"../img/{name}-sombre-en.png")), cap, width=width)


def themes(name):
    def two(l):
        return "".join(f'<img src="../img/{name}-{t}-{l}.png" style="width:60mm;display:inline-block;margin-right:3mm">' for t in ("sombre", "clair"))
    return bi2(f"<div>{two('fr')}</div>", f"<div>{two('en')}</div>")


def annotated(name, marks, items, cap):
    f, e = legend(items)
    def one(l, lst):
        return f'<div style="width:112mm">{marked(f"../img/{name}-sombre-{l}.png", marks)}</div><figcaption style="margin:5px 0">{cap[0 if l == "fr" else 1]}</figcaption>{lst}'
    return bi2(one("fr", f), one("en", e))


d = Doc("interface", "Interface", ("Interface", "Interface"), "../img/cover-interface.jpg")
d.cover(("Le dossier d'interface : principes, couleurs, mesures et chaque écran de l'application.",
         "The interface file: principles, colours, measures and every screen of the app."))

d.add(title(("Principes", "Principles"), ("Flat Mat", "Flat Mat")) +
      text(["Des surfaces mates, sans verre ni dégradé : fond, cartes à bord d'un point, contrôles sur un gris relevé. La couleur sert à désigner : un point par écran, le vert pour ce qui fonctionne, l'orange pour ce qui est à vérifier, le bleu pour l'action principale.",
            "L'application est la copie d'une maquette validée avant le code. Les couleurs viennent du design system Socle."],
           ["Matte surfaces, no glass and no gradient: background, cards with a one-point border, controls on a raised grey. Colour is used to identify: one dot per screen, green for what works, orange for what needs checking, blue for the main action.",
            "The app copies a mock-up approved before any code. Colours come from the Socle design system."], tags=True) +
      table((["Mesure", "Valeur"], ["Measure", "Value"]),
            [(["Fenêtre", "1100 × 740 points"], ["Window", "1100 × 740 points"]),
             (["Barre du haut · barre latérale", "49 · 196 points"], ["Top bar · sidebar", "49 · 196 points"]),
             (["Rayon des cartes · des contrôles", "12 · 8 points"], ["Card · control radius", "12 · 8 points"]),
             (["Marge de page · écart", "14 · 12 points"], ["Page margin · gap", "14 · 12 points"]),
             (["Police", "San Francisco, 13 points ; titres de page 19 points"], ["Typeface", "San Francisco, 13 points; page titles 19 points"])]),
      ("Principes", "Principles"))

colors = [("Fond", "Background", "#131316", "#ece3d0"), ("Carte", "Card", "#1c1c1f", "#f7f1e3"), ("Contrôle", "Control", "#2c2c31", "#e1d6bd"),
          ("Texte", "Text", "#f5f5f7", "#2b2619"), ("Action", "Action", "#0a84ff", "#007aff"), ("Actif", "Working", "#30d158", "#34c759"),
          ("À vérifier", "Check", "#ff9f0a", "#764b06"), ("Marque « m »", "Brand “m”", "#f08a52", "#c4531e")]


def swatches(i):
    def one(c, mode):
        text_color = "#fff" if c in ("#131316", "#1c1c1f", "#2c2c31", "#2b2619", "#0a84ff", "#007aff", "#764b06", "#c4531e") else "#1d1d1f"
        return f'<div class="sw" style="background:{c};color:{text_color}"><b>{mode}</b>{c}</div>'
    cells = "".join(f'<div><div style="font-weight:700;font-size:10pt;margin:4px 0 2px">{c[i]}</div><div class="grid2">{one(c[2], ("Sombre", "Dark")[i])}{one(c[3], ("Clair", "Light")[i])}</div></div>' for c in colors)
    return f'<div class="grid2" style="gap:4px 14px">{cells}</div>'


d.add(title(("Couleurs", "Colours"), ("Deux thèmes", "Two themes")) + bi(swatches(0), swatches(1)) +
      note(("Le thème suit celui de macOS ; en clair, c’est le sable.", "The theme follows macOS; the light one is sand.")), ("Couleurs", "Colours"))

d.add(title(("Charpente", "Frame"), ("Une fenêtre, sept pages", "One window, seven pages")) +
      annotated("disposition", [(8, 3.3), (15, 14.5), (89.5, 10.4), (50, 30), (30, 88), (12, 96.5)],
                [("Boutons de la fenêtre et nom, sur le même axe ; à droite, l'état du service.", "Window buttons and name on one axis; service state on the right."),
                 ("Barre latérale : sept pages.", "Sidebar: seven pages."),
                 ("Action principale de la page.", "The page's main action."),
                 ("Écrans à l'échelle et passage du curseur.", "Screens to scale and pointer crossing."),
                 ("Une carte par écran, avec sa couleur.", "One card per screen, in its colour."),
                 ("Profil en cours.", "Current profile.")],
                ("Page « Disposition ».", "“Arrangement” page.")), ("Charpente", "Frame"))

d.add(title(("Image et son", "Picture and sound"), ("Curseurs et pastilles", "Sliders and pills")) +
      annotated("image", [(52.5, 16.5), (29, 24), (52, 43.5), (91.5, 56.5), (30, 82)],
                [("État DDC réel de l'écran.", "The screen's real DDC state."),
                 ("Curseur : piste de 6 points, poignée de 14, valeur à droite.", "Slider: 6-point track, 14-point knob, value on the right."),
                 ("Entrées vidéo ; celle en cours en bleu.", "Video inputs; the current one in blue."),
                 ("Interrupteurs de synchronisation.", "Syncing switches."),
                 ("Horaires : un clic sur la ligne ouvre ses réglages.", "Schedules: click a row to edit it.")],
                ("Page « Image et son ».", "“Picture and sound” page.")), ("Image et son", "Picture and sound"))

d.add(title(("Résolutions", "Resolutions"), ("Tableaux et pastilles", "Tables and pills")) +
      annotated("resolutions", [(31, 16.6), (38, 23.8), (41.5, 47.3), (91.5, 43.4), (91.5, 62)],
                [("Un tableau par écran, quatre lignes visibles.", "One table per screen, four visible rows."),
                 ("Mode en cours sur fond relevé.", "Current mode on a raised background."),
                 ("Orientation en pastilles.", "Orientation as pills."),
                 ("HiDPI : à venir.", "HiDPI: coming soon."),
                 ("Écrans virtuels et extinction : à venir.", "Virtual screens and switching off: coming soon.")],
                ("Page « Résolutions ».", "“Resolutions” page.")), ("Résolutions", "Resolutions"))

d.add(title(("Large + Portrait", "Wide + Portrait"), ("Dessin, vignettes, règles", "Drawing, thumbnails, rules")) +
      annotated("wide", [(35, 31), (50.5, 47), (86, 25), (92.5, 43), (29, 91.5)],
                [("Écrans à leur taille réelle ; le portrait se glisse de haut en bas.", "Screens at their real size; the portrait drags up and down."),
                 ("Interrupteurs du passage et seuil.", "Crossing switches and threshold."),
                 ("Zones du portrait ; la choisie entourée de bleu.", "Portrait zones; the chosen one outlined in blue."),
                 ("Zones du large.", "Wide zones."),
                 ("Règles par application et bouton « Ajouter… ».", "Per-app rules and the “Add…” button.")],
                ("Page « Large + Portrait ».", "“Wide + Portrait” page.")), ("Large + Portrait", "Wide + Portrait"))

d.add(title(("Menus et Dock", "Menus and Dock"), ("Quatre cartes", "Four cards")) +
      annotated("menus", [(43.5, 16.6), (81, 16.6), (26.5, 36.7), (73, 36.7)],
                [("Menus mal placés : surveillance et correction.", "Misplaced menus: watching and correction."),
                 ("Infobulles bloquées, avec « Relancer ».", "Stuck tooltips, with “Relaunch”."),
                 ("Verrou du Dock et touche ⌥.", "Dock lock and the ⌥ key."),
                 ("Icônes masquées et raccourci ⌃⌥M.", "Hidden icons and the ⌃⌥M shortcut.")],
                ("Page « Menus et Dock ».", "“Menus and Dock” page.")), ("Menus et Dock", "Menus and Dock"))

d.add(title(("Menus et profils", "Menus and profiles"), ("Listes et états", "Lists and states")) +
      pair("menus", ("Menus et Dock : quatre cartes.", "Menus and Dock: four cards."), "98mm") +
      pair("profiles", ("Profils : tableau, contenu, note sur mDESK.", "Profiles: table, contents, mDESK note."), "98mm"), ("Pages", "Pages"))

d.add(title(("Service", "Service"), ("Quatre cartes", "Four cards")) +
      pair("service", ("Service, présence, autorisations, mises à jour.", "Service, presence, permissions, updates."), "122mm") +
      themes("disposition"), ("Pages", "Pages"))

d.add(title(("Icône réduite", "Reduced to icon"), ("Panneau, indicateur", "Panel, indicator")) +
      bi2('<div style="display:flex;gap:6mm;align-items:flex-start"><img src="../img/panneau-sombre-fr.png" style="width:48mm"><img src="../img/panneau-clair-fr.png" style="width:48mm"></div>',
          '<div style="display:flex;gap:6mm;align-items:flex-start"><img src="../img/panneau-sombre-en.png" style="width:48mm"><img src="../img/panneau-clair-en.png" style="width:48mm"></div>') +
      bi2('<img src="../img/indicateur-sombre-fr.png" style="width:56mm;margin-top:6px">', '<img src="../img/indicateur-sombre-en.png" style="width:56mm;margin-top:6px">') +
      text("Icône monochrome dans la barre de menus. Le panneau fait 320 points et s'ouvre sous l'icône, sur l'écran où l'on clique. Aucune infobulle sur l'icône : macOS 27 peut la laisser affichée.",
           "Monochrome menu bar icon. The panel is 320 points wide and opens under the icon, on the screen you click. No tooltip on the icon: macOS 27 can leave it stuck."),
      ("Icône réduite", "Icon"))

d.add(title(("À propos", "About"), ("Et le thème sable", "And the sand theme")) +
      themes("image") +
      bi2('<img src="../img/a-propos-sombre-fr.png" style="width:50mm;margin-top:6px">', '<img src="../img/a-propos-sombre-en.png" style="width:50mm;margin-top:6px">'),
      ("À propos", "About"))

if __name__ == "__main__":
    import os
    print(d.to_pdf(os.path.join(HERE, "..", "pdf")))
