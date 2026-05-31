# Projet ALSI61 — Gestion d'un Établissement Scolaire

**Auteurs** : Varoujan Karakozian, Antonin Lartillot-Auteuil  
**Cours** : Bases de Données Avancées — INGE-1-APP-BDML  
**Enseignante** : Lydia Khelifa Chibout  
**Date de rendu** : 31 mai 2026

---

## Domaine choisi

Gestion d'un établissement scolaire (école primaire / collège).  
Le système permet de gérer les élèves, les professeurs, les classes, les salles,
les matières, les plannings de cours et les notes des élèves.

---

## Règles métier principales

1. Un élève est inscrit dans une et une seule classe à la fois.
2. Une classe regroupe au moins un élève et au maximum 35 élèves.
3. Un professeur enseigne une matière précise dans une classe précise ; une classe
   a exactement un professeur par matière.
4. Parmi les professeurs d'une classe, exactement un est désigné professeur référent.
5. À un instant donné, une salle ne peut accueillir qu'une seule classe.
6. À un instant donné, un professeur ne peut enseigner que dans une seule salle.
7. À un instant donné, une classe ne peut avoir qu'un seul cours.
8. L'heure de fin d'un créneau est strictement postérieure à l'heure de début.
9. Une note est comprise entre 0 et 20.
10. Une matière possède un nom unique et un coefficient strictement positif.

---

## Structure du dépôt

```
ALSI-BDD_KARAKOZIAN_LARTILLOT/
│
├── Livrable.pdf              — Rapport complet (MCD, MLD, dictionnaire)
├── script_creation.sql       — DDL + DML (création des tables + jeu de données)
├── requetes.sql              — Les 15 requêtes SQL
├── README.md                 — Ce fichier
│
└── src/
    └── app_pyqt6.py          — Application graphique (PyQt6)
```

---

## Prérequis

- **Python** 3.9 ou supérieur
- **MySQL** 8.0 ou supérieur

---

## Installation et lancement

### 1. Créer la base de données

Ouvrir MySQL Workbench (ou tout client MySQL) et exécuter le script :

```bash
mysql -u root -p < script_creation.sql
```

Ce script :
- Crée la base `ecole_bdd`
- Crée toutes les tables avec leurs contraintes
- Insère un jeu de données cohérent (8 classes, 10 professeurs, 40 élèves, 70+ notes)

### 2. Créer et activer l'environnement virtuel

```bash
# Créer l'environnement virtuel
python -m venv venv

# Activer l'environnement — Windows
venv\Scripts\activate

# Activer l'environnement — macOS / Linux
source venv/bin/activate
```

> Une fois activé, votre terminal affiche `(venv)` en début de ligne.

### 3. Installer les dépendances

```bash
pip install PyQt6 mysql-connector-python
```

### 4. Configurer la connexion

Ouvrir le fichier `src/app_pyqt6.py` et modifier les paramètres de connexion
en haut du fichier si nécessaire :

```python
def connecter():
    return mysql.connector.connect(
        host     = "localhost",   # adresse du serveur MySQL
        user     = "root",        # nom d'utilisateur
        password = "",            # mot de passe
        database = "ecole_bdd"    # nom de la base
    )
```

### 5. Lancer l'application

```bash
cd src
python app_pyqt6.py
```

---

## Fonctionnalités de l'application

L'application propose une interface graphique de gestion des notes :

| Fonctionnalité | Description |
|---|---|
| **Lister** | Affiche toutes les notes dans un tableau avec code couleur |
| **Filtrer** | Filtre par matière, par classe ou par mot-clé (nom d'élève) |
| **Ajouter** | Saisie guidée : élève → matières de sa classe → prof déduit automatiquement |
| **Modifier** | Modification de la valeur et de la date d'une note existante |
| **Supprimer** | Suppression avec confirmation |
| **Détail** | Fiche complète d'une note avec toutes les données associées |
| **Statistiques** | Moyenne, max, min et nombre de notes par matière |

> **Note** : lors de l'ajout d'une note, le professeur est déduit
> automatiquement à partir de la classe de l'élève et de la matière choisie,
> grâce à la contrainte `UNIQUE(id_classe, id_matiere)` de la table `DonneCours`.
> Il ne peut pas être modifié manuellement.

---

## Dictionnaire des données (résumé)

| Table | Clé primaire | Clés étrangères |
|---|---|---|
| Classe | id\_classe | — |
| Salle | id\_salle | — |
| Matiere | id\_matiere | — |
| Professeur | id\_professeur | id\_matiere\_principale |
| Eleve | id\_eleve | id\_classe |
| DonneCours | (id\_professeur, id\_classe, id\_matiere) | id\_professeur, id\_classe, id\_matiere |
| Planning | id\_planning | id\_professeur, id\_classe, id\_salle |
| Note | id\_note | id\_eleve, id\_professeur, id\_matiere |

---

## Technologies utilisées

| Composant | Technologie |
|---|---|
| Base de données | MySQL 8.0 |
| Langage | Python 3.9+ |
| Interface graphique | PyQt6 |
| Connecteur MySQL | mysql-connector-python |
