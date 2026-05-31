# ============================================================
#  Projet ALSI61 — Interface graphique : Gestion des notes
#  Bibliothèque : PyQt6
#  Installation : pip install PyQt6 mysql-connector-python
#  Auteurs : Varoujan Karakozian, Antonin Lartillot-Auteuil
# ============================================================

import sys
from PyQt6.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, QHBoxLayout,
    QTableWidget, QTableWidgetItem, QPushButton, QLabel, QLineEdit,
    QComboBox, QDialog, QFormLayout, QMessageBox, QHeaderView,
    QFrame, QSplitter, QStatusBar
)
from PyQt6.QtCore import Qt, QDate
from PyQt6.QtGui import QFont, QColor
import mysql.connector
from mysql.connector import Error

def connecter():
    return mysql.connector.connect(
        host     = "localhost",
        user     = "root",
        password = "1234", #change
        database = "ecole_bdd"
    )

class DialogueNote(QDialog):
    def __init__(self, parent, conn, note=None):
        super().__init__(parent)
        self.conn = conn
        self.note = note
        self.setWindowTitle("Modifier la note" if note else "Ajouter une note")
        self.setMinimumWidth(400)
        self.setModal(True)
        self._build_ui()
        if note:
            self._prefill()

    def _build_ui(self):
        layout = QVBoxLayout(self)
        layout.setSpacing(12)
        layout.setContentsMargins(20, 20, 20, 20)

        titre = QLabel("Modifier la note" if self.note else "Nouvelle note")
        titre.setFont(QFont("Segoe UI", 13, QFont.Weight.Bold))
        layout.addWidget(titre)

        form = QFormLayout()
        form.setSpacing(10)

        self.cb_eleve = QComboBox()
        self._charger_eleves()
        self.cb_eleve.currentIndexChanged.connect(self._on_eleve_change)
        form.addRow("Élève :", self.cb_eleve)

        self.cb_matiere = QComboBox()
        form.addRow("Matière :", self.cb_matiere)
        self.cb_matiere.currentIndexChanged.connect(self._on_matiere_change)

        self.inp_prof = QLineEdit()
        self.inp_prof.setReadOnly(True)
        self.inp_prof.setPlaceholderText("Déduit automatiquement…")
        self.inp_prof.setStyleSheet(
            "background-color:#f1f5f9; color:#64748b; border:1px solid #cbd5e1;"
            "border-radius:5px; padding:6px 10px;")
        self._id_professeur_auto = None
        form.addRow("Professeur :", self.inp_prof)

        self.inp_valeur = QLineEdit()
        self.inp_valeur.setPlaceholderText("Entre 0 et 20")
        form.addRow("Note :", self.inp_valeur)

        self.inp_date = QLineEdit()
        self.inp_date.setPlaceholderText("AAAA-MM-JJ")
        self.inp_date.setText(QDate.currentDate().toString("yyyy-MM-dd"))
        form.addRow("Date :", self.inp_date)

        layout.addLayout(form)

        self._on_eleve_change()

        btns = QHBoxLayout()
        btn_annuler = QPushButton("Annuler")
        btn_annuler.clicked.connect(self.reject)
        btn_valider = QPushButton("Valider")
        btn_valider.clicked.connect(self._valider)
        btn_valider.setDefault(True)
        btn_valider.setStyleSheet(
            "background-color:#2563eb;color:white;padding:6px 16px;border-radius:4px;")
        btns.addWidget(btn_annuler)
        btns.addStretch()
        btns.addWidget(btn_valider)
        layout.addLayout(btns)

    def _charger_eleves(self):
        cur = self.conn.cursor()
        cur.execute(
            "SELECT id_eleve, CONCAT(nom,' ',prenom), id_classe "
            "FROM Eleve ORDER BY nom")
        for row in cur.fetchall():
            self.cb_eleve.addItem(row[1], {"id": row[0], "id_classe": row[2]})
        cur.close()

    def _on_eleve_change(self):
        data = self.cb_eleve.currentData()
        if not data:
            return
        id_classe = data["id_classe"]
        self.cb_matiere.blockSignals(True)
        self.cb_matiere.clear()
        cur = self.conn.cursor()
        cur.execute("""
            SELECT m.id_matiere, m.nom_matiere
            FROM Matiere m
            INNER JOIN DonneCours dc ON dc.id_matiere = m.id_matiere
            WHERE dc.id_classe = %s
            ORDER BY m.nom_matiere
        """, (id_classe,))
        for row in cur.fetchall():
            self.cb_matiere.addItem(row[1], row[0])
        cur.close()
        self.cb_matiere.blockSignals(False)
        self._on_matiere_change()

    def _on_matiere_change(self):
        data_eleve = self.cb_eleve.currentData()
        id_matiere = self.cb_matiere.currentData()
        self._id_professeur_auto = None
        self.inp_prof.clear()
        if not data_eleve or not id_matiere:
            return
        id_classe = data_eleve["id_classe"]
        cur = self.conn.cursor()
        cur.execute("""
            SELECT p.id_professeur,
                   CONCAT(p.nom,' ',p.prenom),
                   dc.est_referent
            FROM Professeur p
            INNER JOIN DonneCours dc ON dc.id_professeur = p.id_professeur
            WHERE dc.id_classe  = %s
              AND dc.id_matiere = %s
        """, (id_classe, id_matiere))
        row = cur.fetchone()
        cur.close()
        if row:
            self._id_professeur_auto = row[0]
            label = row[1] + (" ★ (référent)" if row[2] else "")
            self.inp_prof.setText(label)

    def _prefill(self):
        self.cb_eleve.setEnabled(False)
        self.cb_matiere.setEnabled(False)
        self.inp_prof.setEnabled(False)
        self.inp_valeur.setText(str(self.note["valeur"]))
        self.inp_date.setText(str(self.note["date_note"]))
        for i in range(self.cb_eleve.count()):
            if self.cb_eleve.itemData(i)["id"] == self.note["id_eleve"]:
                self.cb_eleve.setCurrentIndex(i)
                break
        self._on_eleve_change()
        for i in range(self.cb_matiere.count()):
            if self.cb_matiere.itemData(i) == self.note["id_matiere"]:
                self.cb_matiere.setCurrentIndex(i)
                break
        self._on_matiere_change()

    def _valider(self):
        try:
            valeur = float(self.inp_valeur.text().replace(",", "."))
            if not (0 <= valeur <= 20):
                raise ValueError
        except ValueError:
            QMessageBox.warning(self, "Erreur", "La note doit être entre 0 et 20.")
            return
        date = self.inp_date.text().strip()
        if not date:
            QMessageBox.warning(self, "Erreur", "Veuillez saisir une date.")
            return
        if not self._id_professeur_auto and not self.note:
            QMessageBox.warning(self, "Erreur", "Aucun professeur trouvé pour cette matière.")
            return
        try:
            cur = self.conn.cursor()
            if self.note:
                cur.execute(
                    "UPDATE Note SET valeur=%s, date_note=%s WHERE id_note=%s",
                    (valeur, date, self.note["id_note"])
                )
            else:
                cur.execute(
                    """INSERT INTO Note (valeur, date_note, id_eleve, id_professeur, id_matiere)
                       VALUES (%s, %s, %s, %s, %s)""",
                    (valeur, date,
                     self.cb_eleve.currentData()["id"],
                     self._id_professeur_auto,
                     self.cb_matiere.currentData())
                )
            self.conn.commit()
            cur.close()
            self.accept()
        except Error as e:
            QMessageBox.critical(self, "Erreur SQL", str(e))


class Fenetreprincipale(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Gestion des Notes — Établissement Scolaire")
        self.setMinimumSize(1050, 650)
        self._connecter()
        self._build_ui()
        self._appliquer_style()
        self.charger_notes()

    def _connecter(self):
        try:
            self.conn = connecter()
            self.status_msg = "Connecté à ecole_bdd"
        except Error as e:
            QMessageBox.critical(self, "Connexion impossible", str(e))
            sys.exit(1)

    def _build_ui(self):
        central = QWidget()
        self.setCentralWidget(central)
        main_layout = QVBoxLayout(central)
        main_layout.setContentsMargins(16, 16, 16, 8)
        main_layout.setSpacing(12)

        header = QHBoxLayout()
        lbl_titre = QLabel("Gestion des Notes")
        lbl_titre.setFont(QFont("Segoe UI", 16, QFont.Weight.Bold))
        header.addWidget(lbl_titre)
        header.addStretch()
        main_layout.addLayout(header)

        barre = QHBoxLayout()

        self.inp_recherche = QLineEdit()
        self.inp_recherche.setPlaceholderText("🔍  Rechercher par nom d'élève…")
        self.inp_recherche.textChanged.connect(self.charger_notes)
        barre.addWidget(self.inp_recherche, 2)

        lbl_filtre = QLabel("Matière :")
        barre.addWidget(lbl_filtre)
        self.cb_filtre_matiere = QComboBox()
        self.cb_filtre_matiere.addItem("Toutes", None)
        self._charger_matieres_filtre()
        self.cb_filtre_matiere.currentIndexChanged.connect(self.charger_notes)
        barre.addWidget(self.cb_filtre_matiere, 1)

        lbl_classe = QLabel("Classe :")
        barre.addWidget(lbl_classe)
        self.cb_filtre_classe = QComboBox()
        self.cb_filtre_classe.addItem("Toutes", None)
        self._charger_classes_filtre()
        self.cb_filtre_classe.currentIndexChanged.connect(self.charger_notes)
        barre.addWidget(self.cb_filtre_classe, 1)

        main_layout.addLayout(barre)

        self.tableau = QTableWidget()
        self.tableau.setColumnCount(7)
        self.tableau.setHorizontalHeaderLabels(
            ["ID", "Élève", "Classe", "Professeur", "Matière", "Note /20", "Date"]
        )
        self.tableau.horizontalHeader().setSectionResizeMode(QHeaderView.ResizeMode.Stretch)
        self.tableau.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows)
        self.tableau.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers)
        self.tableau.setAlternatingRowColors(True)
        self.tableau.verticalHeader().setVisible(False)
        self.tableau.doubleClicked.connect(self._voir_detail)
        main_layout.addWidget(self.tableau)

        sep = QFrame()
        sep.setFrameShape(QFrame.Shape.HLine)
        sep.setFrameShadow(QFrame.Shadow.Sunken)
        main_layout.addWidget(sep)

        stats_layout = QHBoxLayout()
        self.lbl_nb       = QLabel("Notes : —")
        self.lbl_moyenne  = QLabel("Moyenne : —")
        self.lbl_max      = QLabel("Max : —")
        self.lbl_min      = QLabel("Min : —")
        for lbl in [self.lbl_nb, self.lbl_moyenne, self.lbl_max, self.lbl_min]:
            lbl.setFont(QFont("Segoe UI", 10))
            stats_layout.addWidget(lbl)
        stats_layout.addStretch()
        main_layout.addLayout(stats_layout)

        btn_layout = QHBoxLayout()
        actions = [
            ("＋  Ajouter",   "#2563eb", self._ajouter),
            ("✎  Modifier",  "#0891b2", self._modifier),
            ("✕  Supprimer", "#dc2626", self._supprimer),
            ("⊙  Détail",    "#7c3aed", self._voir_detail),
        ]
        for texte, couleur, slot in actions:
            btn = QPushButton(texte)
            btn.setStyleSheet(
                f"background-color:{couleur}; color:white; padding:8px 18px;"
                f"border-radius:5px; font-size:13px;"
            )
            btn.setCursor(Qt.CursorShape.PointingHandCursor)
            btn.clicked.connect(slot)
            btn_layout.addWidget(btn)

        btn_layout.addStretch()
        btn_stats = QPushButton("📊  Statistiques")
        btn_stats.setStyleSheet(
            "background-color:#059669; color:white; padding:8px 18px;"
            "border-radius:5px; font-size:13px;"
        )
        btn_stats.clicked.connect(self._afficher_stats)
        btn_layout.addWidget(btn_stats)
        main_layout.addLayout(btn_layout)

        self.statusBar().showMessage(self.status_msg)

    def _appliquer_style(self):
        self.setStyleSheet("""
            QMainWindow, QWidget  { background-color: #f8fafc; font-family: 'Segoe UI'; }
            QLabel                { color: #1e293b; }
            QLineEdit, QComboBox  {
                border: 1px solid #cbd5e1; border-radius: 5px;
                padding: 6px 10px; background: white; font-size: 13px;
            }
            QLineEdit:focus       { border-color: #2563eb; }
            QTableWidget          {
                border: 1px solid #e2e8f0; border-radius: 6px;
                gridline-color: #f1f5f9; font-size: 13px;
            }
            QHeaderView::section  {
                background-color: #1e40af; color: white;
                padding: 8px; font-size: 13px; font-weight: bold;
                border: none;
            }
            QTableWidget::item:selected { background-color: #dbeafe; color: #1e293b; }
            QTableWidget::item:alternate { background-color: #f8fafc; }
            QPushButton           { font-family: 'Segoe UI'; }
            QStatusBar            { color: #64748b; font-size: 11px; }
        """)

    def _charger_matieres_filtre(self):
        cur = self.conn.cursor()
        cur.execute("SELECT id_matiere, nom_matiere FROM Matiere ORDER BY nom_matiere")
        for row in cur.fetchall():
            self.cb_filtre_matiere.addItem(row[1], row[0])
        cur.close()

    def _charger_classes_filtre(self):
        cur = self.conn.cursor()
        cur.execute("SELECT id_classe, nom_classe FROM Classe ORDER BY nom_classe")
        for row in cur.fetchall():
            self.cb_filtre_classe.addItem(row[1], row[0])
        cur.close()

    def charger_notes(self):
        mot_cle  = self.inp_recherche.text().strip()
        id_mat   = self.cb_filtre_matiere.currentData()
        id_classe = self.cb_filtre_classe.currentData()

        requete = """
            SELECT n.id_note,
                   CONCAT(e.nom,' ',e.prenom),
                   c.nom_classe,
                   CONCAT(p.nom,' ',p.prenom),
                   m.nom_matiere, n.valeur, n.date_note
            FROM Note n
            INNER JOIN Eleve      e ON e.id_eleve      = n.id_eleve
            INNER JOIN Classe     c ON c.id_classe      = e.id_classe
            INNER JOIN Professeur p ON p.id_professeur = n.id_professeur
            INNER JOIN Matiere    m ON m.id_matiere    = n.id_matiere
            WHERE (e.nom LIKE %s OR e.prenom LIKE %s)
        """
        params = [f"%{mot_cle}%", f"%{mot_cle}%"]
        if id_mat:
            requete += " AND n.id_matiere = %s"
            params.append(id_mat)
        if id_classe:
            requete += " AND e.id_classe = %s"
            params.append(id_classe)
        requete += " ORDER BY n.date_note DESC, e.nom ASC"

        cur = self.conn.cursor()
        cur.execute(requete, params)
        lignes = cur.fetchall()
        cur.close()

        self.tableau.setRowCount(len(lignes))
        for i, row in enumerate(lignes):
            for j, val in enumerate(row):
                item = QTableWidgetItem(str(val))
                item.setTextAlignment(Qt.AlignmentFlag.AlignCenter)
                if j == 5:
                    note = float(val)
                    if note >= 16:
                        item.setForeground(QColor("#16a34a"))
                    elif note >= 10:
                        item.setForeground(QColor("#0369a1"))
                    else:
                        item.setForeground(QColor("#dc2626"))
                self.tableau.setItem(i, j, item)

        if lignes:
            valeurs = [float(r[5]) for r in lignes]
            self.lbl_nb.setText(f"Notes : {len(valeurs)}")
            self.lbl_moyenne.setText(f"Moyenne : {sum(valeurs)/len(valeurs):.2f}")
            self.lbl_max.setText(f"Max : {max(valeurs):.2f}")
            self.lbl_min.setText(f"Min : {min(valeurs):.2f}")
        else:
            for lbl in [self.lbl_nb, self.lbl_moyenne, self.lbl_max, self.lbl_min]:
                lbl.setText(lbl.text().split(":")[0] + " : —")

        self.statusBar().showMessage(f"{len(lignes)} note(s) affichée(s)  |  {self.status_msg}")

    def _note_selectionnee(self):
        row = self.tableau.currentRow()
        if row < 0:
            QMessageBox.information(self, "Sélection", "Veuillez sélectionner une note.")
            return None
        id_note = int(self.tableau.item(row, 0).text())
        cur = self.conn.cursor(dictionary=True)
        cur.execute("SELECT * FROM Note WHERE id_note = %s", (id_note,))
        note = cur.fetchone()
        cur.close()
        return note

    def _ajouter(self):
        dlg = DialogueNote(self, self.conn)
        if dlg.exec():
            self.charger_notes()
            self.statusBar().showMessage("Note ajoutée avec succès.")

    def _modifier(self):
        note = self._note_selectionnee()
        if not note:
            return
        dlg = DialogueNote(self, self.conn, note)
        if dlg.exec():
            self.charger_notes()
            self.statusBar().showMessage("Note modifiée avec succès.")

    def _supprimer(self):
        note = self._note_selectionnee()
        if not note:
            return
        rep = QMessageBox.question(
            self, "Confirmer",
            f"Supprimer la note ID {note['id_note']} ({note['valeur']}/20) ?",
            QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No
        )
        if rep == QMessageBox.StandardButton.Yes:
            try:
                cur = self.conn.cursor()
                cur.execute("DELETE FROM Note WHERE id_note=%s", (note["id_note"],))
                self.conn.commit()
                cur.close()
                self.charger_notes()
                self.statusBar().showMessage("Note supprimée.")
            except Error as e:
                QMessageBox.critical(self, "Erreur", str(e))

    def _voir_detail(self):
        note = self._note_selectionnee()
        if not note:
            return
        cur = self.conn.cursor()
        cur.execute("""
            SELECT n.id_note, n.valeur, n.date_note,
                   e.nom, e.prenom, e.date_naissance,
                   c.nom_classe, c.niveau,
                   p.nom, p.prenom,
                   m.nom_matiere, m.coefficient
            FROM Note n
            INNER JOIN Eleve      e ON e.id_eleve      = n.id_eleve
            INNER JOIN Classe     c ON c.id_classe      = e.id_classe
            INNER JOIN Professeur p ON p.id_professeur = n.id_professeur
            INNER JOIN Matiere    m ON m.id_matiere    = n.id_matiere
            WHERE n.id_note = %s
        """, (note["id_note"],))
        r = cur.fetchone()
        cur.close()
        if not r:
            return

        dlg = QDialog(self)
        dlg.setWindowTitle(f"Détail — Note #{r[0]}")
        dlg.setMinimumWidth(360)
        layout = QVBoxLayout(dlg)
        layout.setContentsMargins(20, 20, 20, 20)
        layout.setSpacing(8)

        def ligne(label, valeur, gras=False):
            h = QHBoxLayout()
            l = QLabel(label)
            l.setFixedWidth(130)
            l.setStyleSheet("color:#64748b; font-size:12px;")
            v = QLabel(str(valeur))
            if gras:
                v.setFont(QFont("Segoe UI", 12, QFont.Weight.Bold))
            h.addWidget(l)
            h.addWidget(v)
            layout.addLayout(h)

        note_val = float(r[1])
        couleur = "#16a34a" if note_val >= 16 else ("#0369a1" if note_val >= 10 else "#dc2626")

        titre_lbl = QLabel(f"{note_val:.2f} / 20")
        titre_lbl.setFont(QFont("Segoe UI", 24, QFont.Weight.Bold))
        titre_lbl.setStyleSheet(f"color:{couleur};")
        titre_lbl.setAlignment(Qt.AlignmentFlag.AlignCenter)
        layout.addWidget(titre_lbl)

        sep = QFrame(); sep.setFrameShape(QFrame.Shape.HLine)
        layout.addWidget(sep)

        ligne("Date :", r[2])
        ligne("Élève :", f"{r[3]} {r[4]}")
        ligne("Naissance :", r[5])
        ligne("Classe :", f"{r[6]} ({r[7]})")
        ligne("Professeur :", f"{r[8]} {r[9]}")
        ligne("Matière :", r[10])
        ligne("Coefficient :", r[11])

        btn = QPushButton("Fermer")
        btn.clicked.connect(dlg.accept)
        btn.setStyleSheet("background:#1e40af;color:white;padding:6px 20px;border-radius:4px;")
        layout.addWidget(btn, alignment=Qt.AlignmentFlag.AlignRight)
        dlg.exec()

    def _afficher_stats(self):
        cur = self.conn.cursor()
        cur.execute("""
            SELECT m.nom_matiere,
                   ROUND(AVG(n.valeur),2), MAX(n.valeur),
                   MIN(n.valeur), COUNT(n.id_note)
            FROM Note n
            INNER JOIN Matiere m ON m.id_matiere = n.id_matiere
            GROUP BY m.id_matiere, m.nom_matiere
            ORDER BY AVG(n.valeur) DESC
        """)
        lignes = cur.fetchall()
        cur.close()

        dlg = QDialog(self)
        dlg.setWindowTitle("Statistiques globales par matière")
        dlg.setMinimumWidth(560)
        layout = QVBoxLayout(dlg)
        layout.setContentsMargins(16, 16, 16, 16)

        titre = QLabel("Statistiques par matière")
        titre.setFont(QFont("Segoe UI", 13, QFont.Weight.Bold))
        layout.addWidget(titre)

        tbl = QTableWidget(len(lignes), 5)
        tbl.setHorizontalHeaderLabels(["Matière","Moyenne","Max","Min","Nb notes"])
        tbl.horizontalHeader().setSectionResizeMode(QHeaderView.ResizeMode.Stretch)
        tbl.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers)
        tbl.verticalHeader().setVisible(False)
        tbl.setAlternatingRowColors(True)

        for i, row in enumerate(lignes):
            for j, val in enumerate(row):
                item = QTableWidgetItem(str(val))
                item.setTextAlignment(Qt.AlignmentFlag.AlignCenter)
                tbl.setItem(i, j, item)
        layout.addWidget(tbl)

        btn = QPushButton("Fermer")
        btn.clicked.connect(dlg.accept)
        btn.setStyleSheet("background:#1e40af;color:white;padding:6px 20px;border-radius:4px;")
        layout.addWidget(btn, alignment=Qt.AlignmentFlag.AlignRight)
        dlg.exec()

    def closeEvent(self, event):
        if hasattr(self, 'conn') and self.conn.is_connected():
            self.conn.close()
        event.accept()


if __name__ == "__main__":
    app = QApplication(sys.argv)
    app.setStyle("Fusion")
    fenetre = Fenetreprincipale()
    fenetre.show()
    sys.exit(app.exec())