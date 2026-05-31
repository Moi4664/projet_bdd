-- ============================================================
--  Projet ALSI61 — Gestion d'un Établissement Scolaire
--  Auteurs : Varoujan Karakozian, Antonin Lartillot-Auteuil
--  SGBD    : MySQL
-- ============================================================

DROP DATABASE IF EXISTS ecole_bdd;
CREATE DATABASE IF NOT EXISTS ecole_bdd
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE ecole_bdd;

-- ── Suppression dans l'ordre inverse des dépendances ─────────
DROP TABLE IF EXISTS Note;
DROP TABLE IF EXISTS Planning;
DROP TABLE IF EXISTS DonneCours;
DROP TABLE IF EXISTS Eleve;
DROP TABLE IF EXISTS Professeur;
DROP TABLE IF EXISTS Matiere;
DROP TABLE IF EXISTS Salle;
DROP TABLE IF EXISTS Classe;

-- ============================================================
--  DDL
-- ============================================================

CREATE TABLE Classe (
    id_classe      INT         NOT NULL AUTO_INCREMENT,
    nom_classe     VARCHAR(20) NOT NULL,
    niveau         VARCHAR(20) NOT NULL,
    annee_scolaire YEAR        NOT NULL,
    CONSTRAINT pk_classe     PRIMARY KEY (id_classe),
    CONSTRAINT uq_nom_classe UNIQUE      (nom_classe)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Salle (
    id_salle  INT         NOT NULL AUTO_INCREMENT,
    num_salle VARCHAR(50) NOT NULL,
    batiment  VARCHAR(50)     NULL,
    capacite  INT         NOT NULL,
    CONSTRAINT pk_salle    PRIMARY KEY (id_salle),
    CONSTRAINT uq_salle    UNIQUE      (num_salle),
    CONSTRAINT ck_capacite CHECK       (capacite > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Matiere (
    id_matiere  INT          NOT NULL AUTO_INCREMENT,
    nom_matiere VARCHAR(100) NOT NULL,
    coefficient DECIMAL(3,1) NOT NULL,
    CONSTRAINT pk_matiere     PRIMARY KEY (id_matiere),
    CONSTRAINT uq_matiere     UNIQUE      (nom_matiere),
    CONSTRAINT ck_coefficient CHECK       (coefficient > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Professeur (
    id_professeur         INT          NOT NULL AUTO_INCREMENT,
    nom                   VARCHAR(100) NOT NULL,
    prenom                VARCHAR(100) NOT NULL,
    CONSTRAINT pk_professeur   PRIMARY KEY (id_professeur)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Eleve (
    id_eleve       INT          NOT NULL AUTO_INCREMENT,
    nom            VARCHAR(100) NOT NULL,
    prenom         VARCHAR(100) NOT NULL,
    date_naissance DATE         NOT NULL,
    id_classe      INT          NOT NULL,
    CONSTRAINT pk_eleve        PRIMARY KEY (id_eleve),
    CONSTRAINT fk_eleve_classe FOREIGN KEY (id_classe)
        REFERENCES Classe(id_classe)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Association ternaire : Professeur × Classe × Matière
-- UNIQUE(id_classe, id_matiere) : une classe a exactement 1 prof par matière
CREATE TABLE DonneCours (
    id_professeur INT     NOT NULL,
    id_classe     INT     NOT NULL,
    id_matiere    INT     NOT NULL,
    est_referent  BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_donne_cours       PRIMARY KEY (id_professeur, id_classe, id_matiere),
    CONSTRAINT uq_classe_matiere    UNIQUE      (id_classe, id_matiere),
    CONSTRAINT fk_dc_professeur     FOREIGN KEY (id_professeur)
        REFERENCES Professeur(id_professeur)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_dc_classe         FOREIGN KEY (id_classe)
        REFERENCES Classe(id_classe)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_dc_matiere        FOREIGN KEY (id_matiere)
        REFERENCES Matiere(id_matiere)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Planning (
    id_planning   INT  NOT NULL AUTO_INCREMENT,
    jour          ENUM('Lundi','Mardi','Mercredi','Jeudi','Vendredi') NOT NULL,
    heure_debut   TIME NOT NULL,
    heure_fin     TIME NOT NULL,
    id_professeur INT  NOT NULL,
    id_classe     INT  NOT NULL,
    id_salle      INT  NOT NULL,
    CONSTRAINT pk_planning       PRIMARY KEY (id_planning),
    CONSTRAINT ck_horaire        CHECK       (heure_fin > heure_debut),
    CONSTRAINT uq_prof_creneau   UNIQUE (id_professeur, jour, heure_debut, heure_fin),
    CONSTRAINT uq_classe_creneau UNIQUE (id_classe,     jour, heure_debut, heure_fin),
    CONSTRAINT uq_salle_creneau  UNIQUE (id_salle,      jour, heure_debut, heure_fin),
    CONSTRAINT fk_plan_prof      FOREIGN KEY (id_professeur)
        REFERENCES Professeur(id_professeur)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_plan_classe    FOREIGN KEY (id_classe)
        REFERENCES Classe(id_classe)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_plan_salle     FOREIGN KEY (id_salle)
        REFERENCES Salle(id_salle)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Note (
    id_note       INT          NOT NULL AUTO_INCREMENT,
    valeur        DECIMAL(4,2) NOT NULL,
    date_note     DATE         NOT NULL,
    id_eleve      INT          NOT NULL,
    id_professeur INT          NOT NULL,
    id_matiere    INT          NOT NULL,
    CONSTRAINT pk_note         PRIMARY KEY (id_note),
    CONSTRAINT ck_valeur       CHECK       (valeur >= 0 AND valeur <= 20),
    CONSTRAINT fk_note_eleve   FOREIGN KEY (id_eleve)
        REFERENCES Eleve(id_eleve)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_note_prof    FOREIGN KEY (id_professeur)
        REFERENCES Professeur(id_professeur)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_note_matiere FOREIGN KEY (id_matiere)
        REFERENCES Matiere(id_matiere)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
--  DML — Jeu de données cohérent
-- ============================================================

INSERT INTO Classe (nom_classe, niveau, annee_scolaire) VALUES
    ('CM1-A','CM1',2026), ('CM1-B','CM1',2026),
    ('CM2-A','CM2',2026), ('CM2-B','CM2',2026),
    ('6A','6ème',2026),   ('6B','6ème',2026),
    ('5A','5ème',2026),   ('5B','5ème',2026);

INSERT INTO Salle (num_salle, batiment, capacite) VALUES
    ('S101','Bâtiment A',30), ('S102','Bâtiment A',35),
    ('S103','Bâtiment A',25), ('S201','Bâtiment B',30),
    ('S202','Bâtiment B',35), ('S203','Bâtiment B',28),
    ('S301','Bâtiment C',32), ('S302','Bâtiment C',30);

INSERT INTO Matiere (nom_matiere, coefficient) VALUES
    ('Mathématiques',3.0), ('Français',3.0),
    ('Histoire-Géo',2.0),  ('Sciences',2.0),
    ('Anglais',2.0),       ('Arts plastiques',1.0),
    ('EPS',1.0),           ('Musique',1.0);
-- id : 1=Maths 2=Français 3=Hist 4=Sciences 5=Anglais 6=Arts 7=EPS 8=Musique

INSERT INTO Professeur (nom, prenom) VALUES
    ('Martin',  'Sophie'),  -- 1
    ('Dupont',  'Jean'),  -- 2
    ('Bernard', 'Claire'),  -- 3
    ('Leroy',   'Paul'),  -- 4
    ('Moreau',  'Alice'),  -- 5
    ('Simon',   'Marc'),  -- 6
    ('Laurent', 'Julie'),  -- 7
    ('Petit',   'Thomas'),  -- 8
    ('Garcia',  'Laura'),  -- 9
    ('Roux',    'Nicolas');  -- 10

-- ── DonneCours ───────────────────────────────────────────────
-- Règle : UNIQUE(id_classe, id_matiere) → 1 seul prof par matière par classe
-- est_referent = TRUE pour exactement 1 prof par classe

-- CM1-A (id_classe=1) : Martin référent
INSERT INTO DonneCours VALUES
    (1,1,1,TRUE),  -- Martin    : Maths      (référent)
    (2,1,2,FALSE), -- Dupont    : Français
    (4,1,4,FALSE), -- Leroy     : Sciences
    (3,1,3,FALSE), -- Bernard   : Histoire-Géo
    (5,1,5,FALSE), -- Moreau    : Anglais
    (7,1,7,FALSE), -- Laurent   : EPS
    (6,1,6,FALSE); -- Simon     : Arts plastiques

-- CM1-B (id_classe=2) : Petit référent
INSERT INTO DonneCours VALUES
    (8,2,1,TRUE),  -- Petit     : Maths      (référent)
    (9,2,2,FALSE), -- Garcia    : Français
    (4,2,4,FALSE), -- Leroy     : Sciences
    (10,2,3,FALSE),-- Roux      : Histoire-Géo
    (5,2,5,FALSE), -- Moreau    : Anglais
    (7,2,7,FALSE), -- Laurent   : EPS
    (6,2,8,FALSE); -- Simon     : Musique

-- CM2-A (id_classe=3) : Bernard référent
INSERT INTO DonneCours VALUES
    (1,3,1,FALSE), -- Martin    : Maths
    (2,3,2,FALSE), -- Dupont    : Français
    (3,3,3,TRUE),  -- Bernard   : Histoire-Géo (référent)
    (4,3,4,FALSE), -- Leroy     : Sciences
    (5,3,5,FALSE), -- Moreau    : Anglais
    (7,3,7,FALSE), -- Laurent   : EPS
    (6,3,6,FALSE); -- Simon     : Arts plastiques

-- CM2-B (id_classe=4) : Garcia référente
INSERT INTO DonneCours VALUES
    (8,4,1,FALSE), -- Petit     : Maths
    (9,4,2,TRUE),  -- Garcia    : Français    (référente)
    (10,4,3,FALSE),-- Roux      : Histoire-Géo
    (4,4,4,FALSE), -- Leroy     : Sciences
    (5,4,5,FALSE), -- Moreau    : Anglais
    (7,4,7,FALSE), -- Laurent   : EPS
    (6,4,6,FALSE); -- Simon     : Arts plastiques

-- 6A (id_classe=5) : Moreau référente
INSERT INTO DonneCours VALUES
    (1,5,1,FALSE), -- Martin    : Maths
    (2,5,2,FALSE), -- Dupont    : Français
    (3,5,3,FALSE), -- Bernard   : Histoire-Géo
    (4,5,4,FALSE), -- Leroy     : Sciences
    (5,5,5,TRUE),  -- Moreau    : Anglais     (référente)
    (7,5,7,FALSE), -- Laurent   : EPS
    (6,5,6,FALSE); -- Simon     : Arts plastiques

-- 6B (id_classe=6) : Roux référent
INSERT INTO DonneCours VALUES
    (8,6,1,FALSE), -- Petit     : Maths
    (9,6,2,FALSE), -- Garcia    : Français
    (10,6,3,TRUE), -- Roux      : Histoire-Géo (référent)
    (4,6,4,FALSE), -- Leroy     : Sciences
    (5,6,5,FALSE), -- Moreau    : Anglais
    (7,6,7,FALSE), -- Laurent   : EPS
    (6,6,8,FALSE); -- Simon     : Musique

-- 5A (id_classe=7) : Dupont référent
INSERT INTO DonneCours VALUES
    (1,7,1,FALSE), -- Martin    : Maths
    (2,7,2,TRUE),  -- Dupont    : Français    (référent)
    (3,7,3,FALSE), -- Bernard   : Histoire-Géo
    (4,7,4,FALSE), -- Leroy     : Sciences
    (5,7,5,FALSE), -- Moreau    : Anglais
    (7,7,7,FALSE), -- Laurent   : EPS
    (6,7,6,FALSE); -- Simon     : Arts plastiques

-- 5B (id_classe=8) : Petit référent
INSERT INTO DonneCours VALUES
    (8,8,1,TRUE),  -- Petit     : Maths       (référent)
    (9,8,2,FALSE), -- Garcia    : Français
    (10,8,3,FALSE),-- Roux      : Histoire-Géo
    (4,8,4,FALSE), -- Leroy     : Sciences
    (5,8,5,FALSE), -- Moreau    : Anglais
    (7,8,7,FALSE), -- Laurent   : EPS
    (6,8,6,FALSE); -- Simon     : Arts plastiques

INSERT INTO Eleve (nom, prenom, date_naissance, id_classe) VALUES
    ('Dubois','Emma','2015-03-12',1),    ('Lefevre','Lucas','2015-07-24',1),
    ('Girard','Léa','2015-11-05',1),     ('Bonnet','Nathan','2015-02-18',1),
    ('Francois','Chloé','2015-09-30',1),
    ('Morel','Hugo','2015-04-14',2),     ('Fontaine','Jade','2015-08-22',2),
    ('Rousseau','Théo','2015-01-09',2),  ('Vincent','Camille','2015-06-17',2),
    ('Muller','Axel','2015-12-03',2),
    ('Lefebvre','Inès','2014-03-21',3),  ('Mercier','Tom','2014-07-11',3),
    ('Dumont','Manon','2014-10-28',3),   ('Fournier','Raphaël','2014-02-04',3),
    ('Blanc','Eva','2014-05-16',3),
    ('Garnier','Louis','2014-08-19',4),  ('Faure','Anaïs','2014-11-25',4),
    ('Renard','Baptiste','2014-01-07',4),('Clement','Sofia','2014-04-30',4),
    ('Gauthier','Mathieu','2014-09-13',4),
    ('Perrin','Alexis','2013-02-28',5),  ('Robin','Juliette','2013-06-15',5),
    ('Morin','Ethan','2013-10-01',5),    ('Meunier','Lucie','2013-03-19',5),
    ('Levy','Antoine','2013-07-07',5),
    ('Noel','Pauline','2013-01-23',6),   ('Marchand','Romain','2013-05-11',6),
    ('Chevalier','Ambre','2013-09-04',6),('Berger','Florian','2013-12-17',6),
    ('Caron','Océane','2013-04-26',6),
    ('Aubert','Valentin','2012-02-08',7),('Dufour','Mathilde','2012-06-20',7),
    ('Rey','Bastien','2012-11-14',7),    ('Bourgeois','Clara','2012-03-29',7),
    ('Leclerc','Dorian','2012-08-05',7),
    ('Picard','Romane','2012-01-17',8),  ('Colin','Tristan','2012-05-31',8),
    ('Lemaire','Océane','2012-09-22',8), ('Masson','Killian','2012-12-09',8),
    ('Descamps','Lola','2012-04-13',8);

INSERT INTO Planning (jour,heure_debut,heure_fin,id_professeur,id_classe,id_salle) VALUES
    ('Lundi','08:00','09:00',1,1,1),  ('Lundi','09:00','10:00',2,1,1),
    ('Mardi','08:00','09:00',4,1,2),  ('Mercredi','08:00','09:00',7,1,3),
    ('Jeudi','08:00','09:00',3,1,1),
    ('Lundi','08:00','09:00',8,2,4),  ('Lundi','09:00','10:00',9,2,4),
    ('Mardi','08:00','09:00',5,2,5),  ('Mercredi','08:00','09:00',6,2,6),
    ('Jeudi','08:00','09:00',10,2,4),
    ('Lundi','10:00','11:00',1,3,1),  ('Mardi','09:00','10:00',2,3,2),
    ('Mercredi','09:00','10:00',3,3,3),('Jeudi','09:00','10:00',4,3,4),
    ('Vendredi','08:00','09:00',5,3,5),
    ('Lundi','10:00','11:00',8,4,6),  ('Mardi','09:00','10:00',9,4,7),
    ('Mercredi','09:00','10:00',10,4,8),('Jeudi','09:00','10:00',7,4,3),
    ('Vendredi','08:00','09:00',6,4,6),
    ('Lundi','11:00','12:00',1,5,2),  ('Mardi','10:00','11:00',5,5,3),
    ('Mercredi','10:00','11:00',7,5,7),('Jeudi','10:00','11:00',3,5,5),
    ('Vendredi','09:00','10:00',2,5,1),
    ('Lundi','11:00','12:00',8,6,8),  ('Mardi','10:00','11:00',10,6,4),
    ('Mercredi','10:00','11:00',9,6,5),('Jeudi','10:00','11:00',6,6,2),
    ('Vendredi','09:00','10:00',5,6,8),
    ('Lundi','13:00','14:00',4,7,1),  ('Mardi','11:00','12:00',1,7,3),
    ('Mercredi','11:00','12:00',5,7,4),('Jeudi','11:00','12:00',2,7,6),
    ('Vendredi','10:00','11:00',3,7,7),
    ('Lundi','13:00','14:00',8,8,5),  ('Mardi','11:00','12:00',9,8,6),
    ('Mercredi','11:00','12:00',10,8,7),('Jeudi','11:00','12:00',4,8,8),
    ('Vendredi','10:00','11:00',7,8,2);

-- Notes cohérentes avec DonneCours
-- (id_professeur, id_matiere) doit correspondre à une ligne DonneCours
-- pour la classe de l'élève
INSERT INTO Note (valeur,date_note,id_eleve,id_professeur,id_matiere) VALUES
    -- CM1-A élèves 1-5
    (14.50,'2026-01-15',1,1,1),(12.00,'2026-01-15',2,1,1),
    (17.00,'2026-01-15',3,1,1),(9.50,'2026-01-15',4,1,1),
    (15.00,'2026-01-15',5,1,1),
    (13.00,'2026-01-16',1,2,2),(16.00,'2026-01-16',2,2,2),
    (11.50,'2026-01-16',3,2,2),(14.00,'2026-01-16',4,2,2),
    (10.00,'2026-01-16',5,2,2),
    -- CM1-B élèves 6-10
    (18.00,'2026-01-15',6,8,1),(7.50,'2026-01-15',7,8,1),
    (13.00,'2026-01-15',8,8,1),(15.50,'2026-01-15',9,8,1),
    (11.00,'2026-01-15',10,8,1),
    (12.50,'2026-01-16',6,9,2),(14.00,'2026-01-16',7,9,2),
    (16.50,'2026-01-16',8,9,2),(9.00,'2026-01-16',9,9,2),
    (13.50,'2026-01-16',10,9,2),
    -- CM2-A élèves 11-15
    (16.00,'2026-02-10',11,1,1),(8.00,'2026-02-10',12,1,1),
    (14.00,'2026-02-10',13,1,1),(19.00,'2026-02-10',14,1,1),
    (11.50,'2026-02-10',15,1,1),
    (15.00,'2026-02-12',11,4,4),(13.00,'2026-02-12',12,4,4),
    (17.50,'2026-02-12',13,4,4),(10.00,'2026-02-12',14,4,4),
    (12.00,'2026-02-12',15,4,4),
    -- CM2-B élèves 16-20
    (9.00,'2026-02-10',16,8,1),(14.50,'2026-02-10',17,8,1),
    (12.00,'2026-02-10',18,8,1),(16.00,'2026-02-10',19,8,1),
    (7.50,'2026-02-10',20,8,1),
    -- 6A élèves 21-25
    (13.00,'2026-03-05',21,5,5),(15.50,'2026-03-05',22,5,5),
    (18.00,'2026-03-05',23,5,5),(11.00,'2026-03-05',24,5,5),
    (14.00,'2026-03-05',25,5,5),
    (12.00,'2026-03-07',21,3,3),(16.00,'2026-03-07',22,3,3),
    (9.50,'2026-03-07',23,3,3),(14.50,'2026-03-07',24,3,3),
    (17.00,'2026-03-07',25,3,3),
    -- 6B élèves 26-30
    (10.00,'2026-03-05',26,5,5),(13.50,'2026-03-05',27,5,5),
    (15.00,'2026-03-05',28,5,5),(8.50,'2026-03-05',29,5,5),
    (16.00,'2026-03-05',30,5,5),
    (12.50,'2026-04-11',26,10,3),(9.00,'2026-04-11',27,10,3),
    (14.00,'2026-04-11',28,10,3),(16.50,'2026-04-11',29,10,3),
    (13.00,'2026-04-11',30,10,3),
    -- 5A élèves 31-35
    (14.00,'2026-04-08',31,1,1),(11.50,'2026-04-08',32,1,1),
    (18.50,'2026-04-08',33,1,1),(9.00,'2026-04-08',34,1,1),
    (13.00,'2026-04-08',35,1,1),
    (15.50,'2026-04-10',31,4,4),(12.00,'2026-04-10',32,4,4),
    (16.00,'2026-04-10',33,4,4),(10.50,'2026-04-10',34,4,4),
    (14.50,'2026-04-10',35,4,4),
    -- 5B élèves 36-40
    (13.50,'2026-04-09',36,9,2),(15.00,'2026-04-09',37,9,2),
    (8.00,'2026-04-09',38,9,2),(17.00,'2026-04-09',39,9,2),
    (11.00,'2026-04-09',40,9,2),
    (12.50,'2026-04-11',36,10,3),(9.00,'2026-04-11',37,10,3),
    (14.00,'2026-04-11',38,10,3),(16.50,'2026-04-11',39,10,3),
    (13.00,'2026-04-11',40,10,3);