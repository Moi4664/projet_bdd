-- ============================================================
--  Projet ALSI61 — Requêtes SQL
--  Auteurs : Varoujan Karakozian, Antonin Lartillot-Auteuil
-- ============================================================

-- R1 : Liste de tous les élèves triés alphabétiquement
SELECT id_eleve, nom, prenom, date_naissance
FROM Eleve
ORDER BY nom ASC, prenom ASC;

-- R2 : Élèves nés après le 01/01/2014
SELECT id_eleve, nom, prenom, date_naissance
FROM Eleve
WHERE date_naissance > '2014-01-01'
ORDER BY date_naissance ASC;

-- R3 : Tous les élèves d'une classe donnée (id_classe = 3)
SELECT e.id_eleve, e.nom, e.prenom, e.date_naissance
FROM Eleve e
WHERE e.id_classe = 3
ORDER BY e.nom ASC;

-- R4 : Élèves avec le nom de leur classe (INNER JOIN)
SELECT e.id_eleve, e.nom, e.prenom, c.nom_classe, c.niveau
FROM Eleve e
INNER JOIN Classe c ON e.id_classe = c.id_classe
ORDER BY c.nom_classe ASC, e.nom ASC;

-- R5 : Tous les professeurs avec leur classe référente si elle existe (LEFT JOIN)
SELECT p.id_professeur, p.nom, p.prenom, c.nom_classe
FROM Professeur p
LEFT JOIN DonneCours dc ON dc.id_professeur = p.id_professeur
                       AND dc.est_referent  = TRUE
LEFT JOIN Classe c      ON c.id_classe      = dc.id_classe
GROUP BY p.id_professeur, p.nom, p.prenom, c.nom_classe
ORDER BY p.nom ASC;

-- R6 : Nombre d'élèves par classe avec le nom de la classe
SELECT c.nom_classe, c.niveau, COUNT(e.id_eleve) AS nb_eleves
FROM Classe c
INNER JOIN Eleve e ON c.id_classe = e.id_classe
GROUP BY c.id_classe, c.nom_classe, c.niveau
ORDER BY c.nom_classe ASC;

-- R7 : Nombre de notes par matière, trié par ordre décroissant
SELECT m.nom_matiere, COUNT(n.id_note) AS nb_notes
FROM Matiere m
INNER JOIN Note n ON m.id_matiere = n.id_matiere
GROUP BY m.id_matiere, m.nom_matiere
ORDER BY nb_notes DESC;

-- R8 : Classes ayant plus de 4 élèves notés en Maths
SELECT c.nom_classe, COUNT(n.id_note) AS nb_notes_maths
FROM Classe c
INNER JOIN Eleve   e ON e.id_classe   = c.id_classe
INNER JOIN Note    n ON n.id_eleve    = e.id_eleve
INNER JOIN Matiere m ON m.id_matiere  = n.id_matiere
WHERE m.nom_matiere = 'Mathématiques'
GROUP BY c.id_classe, c.nom_classe
HAVING COUNT(n.id_note) > 4
ORDER BY nb_notes_maths DESC;

-- R9 : Moyenne des notes par matière, uniquement si moyenne > 12
SELECT m.nom_matiere, ROUND(AVG(n.valeur), 2) AS moyenne
FROM Note n
INNER JOIN Matiere m ON n.id_matiere = m.id_matiere
GROUP BY m.id_matiere, m.nom_matiere
HAVING AVG(n.valeur) > 12
ORDER BY moyenne DESC;

-- R10 : Note maximale et minimale par classe
SELECT c.nom_classe,
       MAX(n.valeur) AS note_max,
       MIN(n.valeur) AS note_min
FROM Classe c
INNER JOIN Eleve e ON e.id_classe = c.id_classe
INNER JOIN Note  n ON n.id_eleve  = e.id_eleve
GROUP BY c.id_classe, c.nom_classe
ORDER BY c.nom_classe ASC;

-- R11 : Élèves ayant au moins une note supérieure à la moyenne globale
SELECT DISTINCT e.id_eleve, e.nom, e.prenom
FROM Eleve e
INNER JOIN Note n ON n.id_eleve = e.id_eleve
WHERE n.valeur > (SELECT AVG(valeur) FROM Note)
ORDER BY e.nom ASC;

-- R12 : Professeurs dont toutes les notes attribuées sont >= 10
SELECT p.id_professeur, p.nom, p.prenom
FROM Professeur p
WHERE EXISTS (
    SELECT 1 FROM Note n WHERE n.id_professeur = p.id_professeur
)
AND NOT EXISTS (
    SELECT 1 FROM Note n
    WHERE n.id_professeur = p.id_professeur
    AND   n.valeur < 10
)
ORDER BY p.nom ASC;

-- R13 : Classement des élèves par moyenne décroissante avec RANK()
SELECT e.nom, e.prenom, c.nom_classe,
       ROUND(AVG(n.valeur), 2) AS moyenne,
       RANK() OVER (ORDER BY AVG(n.valeur) DESC) AS classement
FROM Eleve e
INNER JOIN Note   n ON n.id_eleve  = e.id_eleve
INNER JOIN Classe c ON c.id_classe = e.id_classe
GROUP BY e.id_eleve, e.nom, e.prenom, c.nom_classe
ORDER BY classement ASC, e.nom ASC;

-- R14 : Professeurs enseignant dans au moins 2 classes différentes
SELECT p.id_professeur, p.nom, p.prenom,
       COUNT(DISTINCT dc.id_classe) AS nb_classes
FROM Professeur p
INNER JOIN DonneCours dc ON dc.id_professeur = p.id_professeur
GROUP BY p.id_professeur, p.nom, p.prenom
HAVING COUNT(DISTINCT dc.id_classe) >= 2
ORDER BY nb_classes DESC;

-- R15 : Pour chaque matière, l'élève (ou les ex-aequo) ayant la note maximale
SELECT m.nom_matiere, e.nom, e.prenom, n.valeur AS note_max
FROM Note n
INNER JOIN Eleve   e ON e.id_eleve   = n.id_eleve
INNER JOIN Matiere m ON m.id_matiere = n.id_matiere
WHERE n.valeur = (
    SELECT MAX(n2.valeur)
    FROM Note n2
    WHERE n2.id_matiere = n.id_matiere
)
ORDER BY m.nom_matiere ASC, e.nom ASC;