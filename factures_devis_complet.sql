-- =====================================================================
-- factures_devis_complet.sql : base « Factures & Devis » en UN SEUL script
-- MySQL 8.x. Contenu : schéma, contraintes et déclencheurs, vues et procédures,
-- données de test, requêtes métier (+ index), rôles SQL.
-- Exécution : mysql -u root -p --default-character-set=utf8mb4 < factures_devis_complet.sql
-- ATTENTION : la base factures_devis est SUPPRIMÉE puis recréée.
-- =====================================================================

-- #####################  01_schema.sql  #####################
-- =====================================================================
-- 01_schema.sql : création des 16 tables du MLD (mldcommerciale.mwb)
--                 + table COMPTEUR (numérotation sans trou, EBD-05)
-- SGBD : MySQL 8.x (InnoDB, utf8mb4). Exécuter sur une base VIDE.
-- Les clés primaires sont déclarées ici ; les clés étrangères, UNIQUE,
-- CHECK et déclencheurs sont dans 02_contraintes_triggers.sql.
-- =====================================================================
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP DATABASE IF EXISTS factures_devis;
CREATE DATABASE factures_devis CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE factures_devis;

-- 1. Entreprise émettrice (paramétrage, EF-01) : une seule ligne
CREATE TABLE ENTREPRISE (
  id_entreprise   INT          NOT NULL AUTO_INCREMENT,
  raison_sociale  VARCHAR(150) NOT NULL,
  sigle           VARCHAR(50),
  niu             VARCHAR(50),
  rccm            VARCHAR(50),
  coordonnees     TEXT,
  banque_et_rib   VARCHAR(150),
  conditions      TEXT,
  logo            VARCHAR(255),
  cachet          VARCHAR(255),
  signature       VARCHAR(255),
  PRIMARY KEY (id_entreprise)
) ENGINE=InnoDB;

-- 2. Utilisateurs applicatifs (EF-14)
CREATE TABLE UTILISATEUR (
  id_utilisateur     INT          NOT NULL AUTO_INCREMENT,
  login              VARCHAR(50)  NOT NULL,
  nom_utilisateur    VARCHAR(100) NOT NULL,
  hash_mot_de_passe  VARCHAR(255) NOT NULL,
  role               VARCHAR(50)  NOT NULL,
  actif              TINYINT(1)   NOT NULL DEFAULT 1,
  PRIMARY KEY (id_utilisateur)
) ENGINE=InnoDB;

-- 3. Taux de TVA
CREATE TABLE TAUX_TVA (
  code_taux     VARCHAR(20)  NOT NULL,
  libelle_taux  VARCHAR(100) NOT NULL,
  taux          DECIMAL(5,2) NOT NULL,
  date_effet    DATE         NOT NULL,
  PRIMARY KEY (code_taux)
) ENGINE=InnoDB;

-- 4. Clients
CREATE TABLE CLIENT (
  code_client  VARCHAR(30)  NOT NULL,
  type_client  VARCHAR(30)  NOT NULL,
  nom_client   VARCHAR(150) NOT NULL,
  niu_client   VARCHAR(50),
  telephone    VARCHAR(30),
  email        VARCHAR(150),
  archive      TINYINT(1)   NOT NULL DEFAULT 0,
  PRIMARY KEY (code_client)
) ENGINE=InnoDB;

-- 5. Familles d'articles
CREATE TABLE FAMILLE (
  code_famille     VARCHAR(30)  NOT NULL,
  libelle_famille  VARCHAR(100) NOT NULL,
  PRIMARY KEY (code_famille)
) ENGINE=InnoDB;

-- 6. Unités
CREATE TABLE UNITE (
  code_unite     VARCHAR(20) NOT NULL,
  libelle_unite  VARCHAR(50) NOT NULL,
  PRIMARY KEY (code_unite)
) ENGINE=InnoDB;

-- 7. Journal d'audit (EF-17)
CREATE TABLE JOURNAL (
  id_journal      INT         NOT NULL AUTO_INCREMENT,
  horodatage      DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  action          VARCHAR(50) NOT NULL,
  table_cible     VARCHAR(50) NOT NULL,
  id_cible        VARCHAR(50) NOT NULL,
  detail          TEXT,
  id_utilisateur  INT         NOT NULL,
  PRIMARY KEY (id_journal)
) ENGINE=InnoDB;

-- 8. Adresses des clients (facturation, chantier...)
CREATE TABLE ADRESSE (
  id_adresse      INT          NOT NULL AUTO_INCREMENT,
  nature_adresse  VARCHAR(50)  NOT NULL,
  rue             VARCHAR(150),
  quartier        VARCHAR(100),
  ville           VARCHAR(100) NOT NULL,
  boite_postale   VARCHAR(50),
  code_client     VARCHAR(30)  NOT NULL,
  PRIMARY KEY (id_adresse)
) ENGINE=InnoDB;

-- 9. Catalogue d'articles
CREATE TABLE ARTICLE (
  ref_article        VARCHAR(50)   NOT NULL,
  designation        VARCHAR(200)  NOT NULL,
  nature_article     VARCHAR(50)   NOT NULL,
  prix_catalogue_ht  DECIMAL(15,2) NOT NULL,
  code_unite         VARCHAR(20)   NOT NULL,
  code_famille       VARCHAR(30)   NOT NULL,
  PRIMARY KEY (ref_article)
) ENGINE=InnoDB;

-- 10. Document (supertype : devis, facture, avoir)
--     numero et date_emission restent NULL tant que le document est BROUILLON.
CREATE TABLE DOCUMENT (
  id_document             INT           NOT NULL AUTO_INCREMENT,
  numero                  VARCHAR(50),
  type_document           VARCHAR(20)   NOT NULL,
  date_creation           DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  date_emission           DATE,
  statut                  VARCHAR(30)   NOT NULL,
  taux_remise             DECIMAL(5,2)  DEFAULT 0.00,
  montant_remise          DECIMAL(15,2) DEFAULT 0.00,
  exonere                 TINYINT(1)    NOT NULL DEFAULT 0,
  motif_exoneration       VARCHAR(255),
  id_utilisateur          INT           NOT NULL,
  code_taux               VARCHAR(20)   NOT NULL,
  code_client             VARCHAR(30)   NOT NULL,
  id_adresse_facturation  INT,
  id_adresse_execution    INT,
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

-- 11-13. Sous-types de DOCUMENT
CREATE TABLE DEVIS (
  id_document          INT NOT NULL,
  duree_validite_jours INT NOT NULL,
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

CREATE TABLE FACTURE (
  id_document        INT  NOT NULL,
  date_echeance      DATE NOT NULL,
  id_document_devis  INT,
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

CREATE TABLE AVOIR (
  id_document          INT          NOT NULL,
  motif_avoir          VARCHAR(255) NOT NULL,
  id_document_facture  INT          NOT NULL,
  PRIMARY KEY (id_document)
) ENGINE=InnoDB;

-- 14. Sections d'un document (clé composée)
CREATE TABLE SECTION (
  id_document    INT          NOT NULL,
  num_section    INT          NOT NULL,
  titre_section  VARCHAR(150) NOT NULL,
  PRIMARY KEY (id_document, num_section)
) ENGINE=InnoDB;

-- 15. Lignes d'une section (clé composée)
--     Fourniture : quantite x pu ; main-d'oeuvre : nb_jours x nb_personnes x pu (RG-10)
CREATE TABLE LIGNE (
  id_document      INT           NOT NULL,
  num_section      INT           NOT NULL,
  num_ligne        INT           NOT NULL,
  libelle_ligne    VARCHAR(255)  NOT NULL,
  quantite         DECIMAL(10,2) NOT NULL DEFAULT 1.00,
  nb_jours         DECIMAL(10,2) DEFAULT 1.00,
  nb_personnes     INT           DEFAULT 1,
  pu_applique_ht   DECIMAL(15,2) NOT NULL,
  ref_article      VARCHAR(50)   NOT NULL,
  PRIMARY KEY (id_document, num_section, num_ligne)
) ENGINE=InnoDB;

-- 16. Règlements d'une facture
CREATE TABLE REGLEMENT (
  num_reglement        VARCHAR(50)   NOT NULL,
  date_reglement       DATE          NOT NULL,
  montant              DECIMAL(15,2) NOT NULL,
  mode_paiement        VARCHAR(50)   NOT NULL,
  reference_paiement   VARCHAR(100),
  id_document_facture  INT           NOT NULL,
  PRIMARY KEY (num_reglement)
) ENGINE=InnoDB;

-- 17. Ajout justifié : compteur de numérotation (un par type et par année)
CREATE TABLE COMPTEUR (
  type_document    VARCHAR(20) NOT NULL,
  annee            INT         NOT NULL,
  derniere_valeur  INT         NOT NULL DEFAULT 0,
  PRIMARY KEY (type_document, annee)
) ENGINE=InnoDB;

SET FOREIGN_KEY_CHECKS = 1;

-- #####################  02_contraintes_triggers.sql  #####################
-- =====================================================================
-- 02_contraintes_triggers.sql : contraintes NOMMÉES (FK, UNIQUE, CHECK)
--                               et déclencheurs (RG-15, RG-18, D7...)
-- À exécuter après 01_schema.sql.
-- Convention : pk implicite ; fk_<table>_<cible> ; uq_<table>_<champ> ;
--              ck_<table>_<règle> ; trg_<table>_<b|a><i|u|d>
-- Les messages des SIGNAL sont déjà en français : l'application peut
-- les afficher tels quels ou les remplacer via la table du §4.5.
-- =====================================================================
SET NAMES utf8mb4;
USE factures_devis;

-- ---------------------------------------------------------------------
-- A. CLÉS ÉTRANGÈRES (noms repris du modèle Workbench)
-- ---------------------------------------------------------------------
ALTER TABLE JOURNAL
  ADD CONSTRAINT fk_journal_utilisateur FOREIGN KEY (id_utilisateur) REFERENCES UTILISATEUR (id_utilisateur);

ALTER TABLE ADRESSE
  ADD CONSTRAINT fk_adresse_client FOREIGN KEY (code_client) REFERENCES CLIENT (code_client);

ALTER TABLE ARTICLE
  ADD CONSTRAINT fk_article_unite   FOREIGN KEY (code_unite)   REFERENCES UNITE (code_unite),
  ADD CONSTRAINT fk_article_famille FOREIGN KEY (code_famille) REFERENCES FAMILLE (code_famille);

ALTER TABLE DOCUMENT
  ADD CONSTRAINT fk_document_utilisateur  FOREIGN KEY (id_utilisateur)         REFERENCES UTILISATEUR (id_utilisateur),
  ADD CONSTRAINT fk_document_tva          FOREIGN KEY (code_taux)              REFERENCES TAUX_TVA (code_taux),
  ADD CONSTRAINT fk_document_client       FOREIGN KEY (code_client)            REFERENCES CLIENT (code_client),
  ADD CONSTRAINT fk_document_adr_facturer FOREIGN KEY (id_adresse_facturation) REFERENCES ADRESSE (id_adresse),
  ADD CONSTRAINT fk_document_adr_executer FOREIGN KEY (id_adresse_execution)   REFERENCES ADRESSE (id_adresse);

ALTER TABLE DEVIS
  ADD CONSTRAINT fk_devis_document FOREIGN KEY (id_document) REFERENCES DOCUMENT (id_document) ON DELETE CASCADE;

ALTER TABLE FACTURE
  ADD CONSTRAINT fk_facture_document        FOREIGN KEY (id_document)       REFERENCES DOCUMENT (id_document) ON DELETE CASCADE,
  ADD CONSTRAINT fk_facture_devis_convertir FOREIGN KEY (id_document_devis) REFERENCES DEVIS (id_document);

ALTER TABLE AVOIR
  ADD CONSTRAINT fk_avoir_document         FOREIGN KEY (id_document)         REFERENCES DOCUMENT (id_document) ON DELETE CASCADE,
  ADD CONSTRAINT fk_avoir_facture_corriger FOREIGN KEY (id_document_facture) REFERENCES FACTURE (id_document);

ALTER TABLE SECTION
  ADD CONSTRAINT fk_section_document FOREIGN KEY (id_document) REFERENCES DOCUMENT (id_document) ON DELETE CASCADE;

ALTER TABLE LIGNE
  ADD CONSTRAINT fk_ligne_section FOREIGN KEY (id_document, num_section) REFERENCES SECTION (id_document, num_section) ON DELETE CASCADE,
  ADD CONSTRAINT fk_ligne_article FOREIGN KEY (ref_article) REFERENCES ARTICLE (ref_article);

ALTER TABLE REGLEMENT
  ADD CONSTRAINT fk_reglement_facture FOREIGN KEY (id_document_facture) REFERENCES FACTURE (id_document);

-- ---------------------------------------------------------------------
-- B. UNICITÉS
-- ---------------------------------------------------------------------
ALTER TABLE UTILISATEUR ADD CONSTRAINT uq_utilisateur_login      UNIQUE (login);
ALTER TABLE DOCUMENT    ADD CONSTRAINT uq_document_numero        UNIQUE (numero);
ALTER TABLE ARTICLE     ADD CONSTRAINT uq_article_designation    UNIQUE (designation);   -- CT-04
ALTER TABLE CLIENT      ADD CONSTRAINT uq_client_niu             UNIQUE (niu_client);
ALTER TABLE FAMILLE     ADD CONSTRAINT uq_famille_libelle        UNIQUE (libelle_famille);
ALTER TABLE UNITE       ADD CONSTRAINT uq_unite_libelle          UNIQUE (libelle_unite);

-- ---------------------------------------------------------------------
-- C. CONTRAINTES CHECK
-- ---------------------------------------------------------------------
ALTER TABLE UTILISATEUR
  ADD CONSTRAINT ck_utilisateur_role CHECK (role IN ('ADMIN','COMMERCIAL','COMPTABLE')),
  ADD CONSTRAINT ck_utilisateur_actif CHECK (actif IN (0,1));

ALTER TABLE TAUX_TVA
  ADD CONSTRAINT ck_taux_tva_taux CHECK (taux >= 0 AND taux <= 100);

ALTER TABLE CLIENT
  ADD CONSTRAINT ck_client_type CHECK (type_client IN ('PERSONNE_MORALE','PERSONNE_PHYSIQUE')),
  ADD CONSTRAINT ck_client_niu_morale CHECK (type_client <> 'PERSONNE_MORALE' OR niu_client IS NOT NULL),
  ADD CONSTRAINT ck_client_archive CHECK (archive IN (0,1));

ALTER TABLE ADRESSE
  ADD CONSTRAINT ck_adresse_nature CHECK (nature_adresse IN ('SIEGE','FACTURATION','CHANTIER','AUTRE'));

ALTER TABLE ARTICLE
  ADD CONSTRAINT ck_article_prix   CHECK (prix_catalogue_ht > 0),                                  -- CT-03
  ADD CONSTRAINT ck_article_nature CHECK (nature_article IN ('FOURNITURE','MAIN_OEUVRE','SERVICE'));

ALTER TABLE DOCUMENT
  ADD CONSTRAINT ck_document_type CHECK (type_document IN ('DEVIS','FACTURE','AVOIR')),
  ADD CONSTRAINT ck_document_statut CHECK (statut IN
      ('BROUILLON','ENVOYE','ACCEPTE','REFUSE','EXPIRE','EMISE','PART_PAYEE','PAYEE','ANNULEE_AVOIR','EMIS')),
  ADD CONSTRAINT ck_document_type_statut CHECK (
      (type_document = 'DEVIS'   AND statut IN ('BROUILLON','ENVOYE','ACCEPTE','REFUSE','EXPIRE'))
   OR (type_document = 'FACTURE' AND statut IN ('BROUILLON','EMISE','PART_PAYEE','PAYEE','ANNULEE_AVOIR'))
   OR (type_document = 'AVOIR'   AND statut IN ('BROUILLON','EMIS'))),
  ADD CONSTRAINT ck_document_emission CHECK (
      (statut = 'BROUILLON' AND numero IS NULL AND date_emission IS NULL)
   OR (statut <> 'BROUILLON' AND numero IS NOT NULL AND date_emission IS NOT NULL)),
  ADD CONSTRAINT ck_document_numero_format CHECK (numero IS NULL OR numero REGEXP '^(DEV|FAC|AV)-[0-9]{4}-[0-9]{4}$'),
  ADD CONSTRAINT ck_document_taux_remise CHECK (taux_remise IS NULL OR (taux_remise >= 0 AND taux_remise <= 100)),
  ADD CONSTRAINT ck_document_montant_remise CHECK (montant_remise IS NULL OR montant_remise >= 0),
  ADD CONSTRAINT ck_document_remise_exclusive CHECK (COALESCE(taux_remise,0) = 0 OR COALESCE(montant_remise,0) = 0),   -- D8
  ADD CONSTRAINT ck_document_exoneration CHECK (exonere = 0 OR motif_exoneration IS NOT NULL);

ALTER TABLE DEVIS
  ADD CONSTRAINT ck_devis_validite CHECK (duree_validite_jours > 0);

ALTER TABLE SECTION
  ADD CONSTRAINT ck_section_num CHECK (num_section > 0);

ALTER TABLE LIGNE
  ADD CONSTRAINT ck_ligne_quantite CHECK (quantite > 0),                                           -- CT-03
  ADD CONSTRAINT ck_ligne_pu       CHECK (pu_applique_ht > 0),
  ADD CONSTRAINT ck_ligne_jours    CHECK (nb_jours IS NULL OR nb_jours > 0),
  ADD CONSTRAINT ck_ligne_personnes CHECK (nb_personnes IS NULL OR nb_personnes > 0),
  ADD CONSTRAINT ck_ligne_num      CHECK (num_ligne > 0);

ALTER TABLE REGLEMENT
  ADD CONSTRAINT ck_reglement_montant CHECK (montant > 0),
  ADD CONSTRAINT ck_reglement_mode CHECK (mode_paiement IN ('ESPECES','VIREMENT','CHEQUE','MOBILE_MONEY','CARTE'));

ALTER TABLE COMPTEUR
  ADD CONSTRAINT ck_compteur_type   CHECK (type_document IN ('DEVIS','FACTURE','AVOIR')),
  ADD CONSTRAINT ck_compteur_valeur CHECK (derniere_valeur >= 0);

-- ---------------------------------------------------------------------
-- D. PROCÉDURES D'ASSERTION (utilisées par les déclencheurs)
-- ---------------------------------------------------------------------
DELIMITER $$

CREATE PROCEDURE p_assert_brouillon(IN p_id INT)
BEGIN
  DECLARE v_statut VARCHAR(30) DEFAULT NULL;
  SELECT statut INTO v_statut FROM DOCUMENT WHERE id_document = p_id;
  IF v_statut IS NOT NULL AND v_statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
      'Ce document est émis : il ne peut plus être modifié. Établissez une facture d’avoir.';
  END IF;
END$$

CREATE PROCEDURE p_assert_type(IN p_id INT, IN p_type VARCHAR(20))
BEGIN
  DECLARE v_type VARCHAR(20) DEFAULT NULL;
  SELECT type_document INTO v_type FROM DOCUMENT WHERE id_document = p_id;
  IF v_type IS NULL OR v_type <> p_type THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le type du document ne correspond pas à cette opération.';
  END IF;
END$$

-- ---------------------------------------------------------------------
-- E. DÉCLENCHEURS
-- ---------------------------------------------------------------------

-- E1. ENTREPRISE : une seule entreprise émettrice
CREATE TRIGGER trg_entreprise_bi BEFORE INSERT ON ENTREPRISE FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM ENTREPRISE) >= 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Une seule entreprise émettrice est autorisée : modifiez la ligne existante.';
  END IF;
END$$

-- E2. DOCUMENT : création, immuabilité (RG-15, CT-05), cycle de vie, adresses du client (D7)
CREATE TRIGGER trg_document_bi BEFORE INSERT ON DOCUMENT FOR EACH ROW
BEGIN
  IF NEW.statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un document est créé en BROUILLON ; le numéro s’attribue à l’émission.';
  END IF;
  IF NEW.id_adresse_facturation IS NOT NULL AND NOT EXISTS
     (SELECT 1 FROM ADRESSE WHERE id_adresse = NEW.id_adresse_facturation AND code_client = NEW.code_client) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cette adresse de facturation n’appartient pas à ce client.';
  END IF;
  IF NEW.id_adresse_execution IS NOT NULL AND NOT EXISTS
     (SELECT 1 FROM ADRESSE WHERE id_adresse = NEW.id_adresse_execution AND code_client = NEW.code_client) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce lieu d’exécution n’appartient pas à ce client.';
  END IF;
END$$

CREATE TRIGGER trg_document_bu BEFORE UPDATE ON DOCUMENT FOR EACH ROW
BEGIN
  IF NEW.type_document <> OLD.type_document THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le type d’un document ne peut pas être changé.';
  END IF;

  IF OLD.statut <> 'BROUILLON' THEN
    -- document émis : seul le statut peut évoluer, et selon le cycle de vie
    IF NOT (NEW.numero <=> OLD.numero) OR NOT (NEW.date_creation <=> OLD.date_creation)
       OR NOT (NEW.date_emission <=> OLD.date_emission) OR NOT (NEW.taux_remise <=> OLD.taux_remise)
       OR NOT (NEW.montant_remise <=> OLD.montant_remise) OR NOT (NEW.exonere <=> OLD.exonere)
       OR NOT (NEW.motif_exoneration <=> OLD.motif_exoneration) OR NOT (NEW.id_utilisateur <=> OLD.id_utilisateur)
       OR NOT (NEW.code_taux <=> OLD.code_taux) OR NOT (NEW.code_client <=> OLD.code_client)
       OR NOT (NEW.id_adresse_facturation <=> OLD.id_adresse_facturation)
       OR NOT (NEW.id_adresse_execution <=> OLD.id_adresse_execution) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
        'Ce document est émis : il ne peut plus être modifié. Établissez une facture d’avoir.';
    END IF;
    IF NEW.statut <> OLD.statut AND NOT (
         (OLD.statut = 'ENVOYE'     AND NEW.statut IN ('ACCEPTE','REFUSE','EXPIRE'))
      OR (OLD.statut = 'EMISE'      AND NEW.statut IN ('PART_PAYEE','PAYEE','ANNULEE_AVOIR'))
      OR (OLD.statut = 'PART_PAYEE' AND NEW.statut IN ('PAYEE','ANNULEE_AVOIR'))
      OR (OLD.statut = 'PAYEE'      AND NEW.statut = 'ANNULEE_AVOIR')) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce changement de statut n’est pas autorisé par le cycle de vie.';
    END IF;
  ELSE
    -- brouillon : modifiable ; premier statut imposé selon le type
    IF NEW.statut <> 'BROUILLON' AND NOT (
         (NEW.type_document = 'DEVIS'   AND NEW.statut = 'ENVOYE')
      OR (NEW.type_document = 'FACTURE' AND NEW.statut = 'EMISE')
      OR (NEW.type_document = 'AVOIR'   AND NEW.statut = 'EMIS')) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un brouillon ne peut être que modifié ou émis.';
    END IF;
    IF NEW.id_adresse_facturation IS NOT NULL AND NOT EXISTS
       (SELECT 1 FROM ADRESSE WHERE id_adresse = NEW.id_adresse_facturation AND code_client = NEW.code_client) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cette adresse de facturation n’appartient pas à ce client.';
    END IF;
    IF NEW.id_adresse_execution IS NOT NULL AND NOT EXISTS
       (SELECT 1 FROM ADRESSE WHERE id_adresse = NEW.id_adresse_execution AND code_client = NEW.code_client) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce lieu d’exécution n’appartient pas à ce client.';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_document_bd BEFORE DELETE ON DOCUMENT FOR EACH ROW
BEGIN
  IF OLD.statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
      'Ce document est émis : il ne peut plus être supprimé. Établissez une facture d’avoir.';
  END IF;
END$$

-- E3. Sous-types : cohérence du type, brouillon uniquement
CREATE TRIGGER trg_devis_bi BEFORE INSERT ON DEVIS FOR EACH ROW
BEGIN
  CALL p_assert_type(NEW.id_document, 'DEVIS');
  CALL p_assert_brouillon(NEW.id_document);
END$$
CREATE TRIGGER trg_devis_bu BEFORE UPDATE ON DEVIS FOR EACH ROW
BEGIN
  CALL p_assert_brouillon(OLD.id_document);
END$$
CREATE TRIGGER trg_devis_bd BEFORE DELETE ON DEVIS FOR EACH ROW
BEGIN
  CALL p_assert_brouillon(OLD.id_document);
END$$

CREATE TRIGGER trg_facture_bi BEFORE INSERT ON FACTURE FOR EACH ROW
BEGIN
  CALL p_assert_type(NEW.id_document, 'FACTURE');
  CALL p_assert_brouillon(NEW.id_document);
  IF NEW.id_document_devis IS NOT NULL THEN
    CALL p_assert_type(NEW.id_document_devis, 'DEVIS');
  END IF;
END$$
CREATE TRIGGER trg_facture_bu BEFORE UPDATE ON FACTURE FOR EACH ROW
BEGIN
  CALL p_assert_brouillon(OLD.id_document);
END$$
CREATE TRIGGER trg_facture_bd BEFORE DELETE ON FACTURE FOR EACH ROW
BEGIN
  CALL p_assert_brouillon(OLD.id_document);
END$$

CREATE TRIGGER trg_avoir_bi BEFORE INSERT ON AVOIR FOR EACH ROW
BEGIN
  CALL p_assert_type(NEW.id_document, 'AVOIR');
  CALL p_assert_brouillon(NEW.id_document);
  CALL p_assert_type(NEW.id_document_facture, 'FACTURE');
END$$
CREATE TRIGGER trg_avoir_bu BEFORE UPDATE ON AVOIR FOR EACH ROW
BEGIN
  CALL p_assert_brouillon(OLD.id_document);
END$$
CREATE TRIGGER trg_avoir_bd BEFORE DELETE ON AVOIR FOR EACH ROW
BEGIN
  CALL p_assert_brouillon(OLD.id_document);
END$$

-- E4. SECTION et LIGNE : modifiables seulement dans un brouillon (CT-05)
CREATE TRIGGER trg_section_bi BEFORE INSERT ON SECTION FOR EACH ROW
BEGIN CALL p_assert_brouillon(NEW.id_document); END$$
CREATE TRIGGER trg_section_bu BEFORE UPDATE ON SECTION FOR EACH ROW
BEGIN CALL p_assert_brouillon(OLD.id_document); CALL p_assert_brouillon(NEW.id_document); END$$
CREATE TRIGGER trg_section_bd BEFORE DELETE ON SECTION FOR EACH ROW
BEGIN CALL p_assert_brouillon(OLD.id_document); END$$

CREATE TRIGGER trg_ligne_bi BEFORE INSERT ON LIGNE FOR EACH ROW
BEGIN
  DECLARE v_nature VARCHAR(50) DEFAULT NULL;
  CALL p_assert_brouillon(NEW.id_document);
  SELECT nature_article INTO v_nature FROM ARTICLE WHERE ref_article = NEW.ref_article;
  IF v_nature = 'MAIN_OEUVRE' AND (NEW.nb_jours IS NULL OR NEW.nb_personnes IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Une ligne de main-d’œuvre exige un nombre de jours et de personnes.';
  END IF;
END$$
CREATE TRIGGER trg_ligne_bu BEFORE UPDATE ON LIGNE FOR EACH ROW
BEGIN
  DECLARE v_nature VARCHAR(50) DEFAULT NULL;
  CALL p_assert_brouillon(OLD.id_document);
  CALL p_assert_brouillon(NEW.id_document);
  SELECT nature_article INTO v_nature FROM ARTICLE WHERE ref_article = NEW.ref_article;
  IF v_nature = 'MAIN_OEUVRE' AND (NEW.nb_jours IS NULL OR NEW.nb_personnes IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Une ligne de main-d’œuvre exige un nombre de jours et de personnes.';
  END IF;
END$$
CREATE TRIGGER trg_ligne_bd BEFORE DELETE ON LIGNE FOR EACH ROW
BEGIN CALL p_assert_brouillon(OLD.id_document); END$$

-- E5. REGLEMENT : pas de dépassement du reste à payer (RG-18), statut de la facture
CREATE TRIGGER trg_reglement_bi BEFORE INSERT ON REGLEMENT FOR EACH ROW
BEGIN
  DECLARE v_type   VARCHAR(20)   DEFAULT NULL;
  DECLARE v_statut VARCHAR(30)   DEFAULT NULL;
  DECLARE v_ttc    DECIMAL(15,2) DEFAULT 0;
  DECLARE v_deja   DECIMAL(15,2) DEFAULT 0;
  -- verrou sur la facture : deux règlements simultanés sont sérialisés
  SELECT type_document, statut INTO v_type, v_statut
    FROM DOCUMENT WHERE id_document = NEW.id_document_facture FOR UPDATE;
  IF v_type IS NULL OR v_type <> 'FACTURE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un règlement doit se rattacher à une facture.';
  END IF;
  IF v_statut NOT IN ('EMISE','PART_PAYEE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cette facture n’accepte pas de règlement dans son état actuel.';
  END IF;
  SELECT total_ttc INTO v_ttc FROM v_totaux_document WHERE id_document = NEW.id_document_facture;
  SELECT COALESCE(SUM(montant),0) INTO v_deja FROM REGLEMENT WHERE id_document_facture = NEW.id_document_facture;
  IF v_deja + NEW.montant > v_ttc THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce règlement dépasse le reste à payer de la facture.';
  END IF;
END$$

CREATE TRIGGER trg_reglement_ai AFTER INSERT ON REGLEMENT FOR EACH ROW
BEGIN
  DECLARE v_ttc   DECIMAL(15,2) DEFAULT 0;
  DECLARE v_regle DECIMAL(15,2) DEFAULT 0;
  SELECT total_ttc INTO v_ttc FROM v_totaux_document WHERE id_document = NEW.id_document_facture;
  SELECT COALESCE(SUM(montant),0) INTO v_regle FROM REGLEMENT WHERE id_document_facture = NEW.id_document_facture;
  UPDATE DOCUMENT SET statut = IF(v_regle >= v_ttc, 'PAYEE', 'PART_PAYEE')
   WHERE id_document = NEW.id_document_facture;
END$$

CREATE TRIGGER trg_reglement_bu BEFORE UPDATE ON REGLEMENT FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un règlement enregistré ne peut pas être modifié.';
END$$
CREATE TRIGGER trg_reglement_bd BEFORE DELETE ON REGLEMENT FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un règlement enregistré ne peut pas être supprimé.';
END$$

-- E6. JOURNAL : lecture seule (EF-17)
CREATE TRIGGER trg_journal_bu BEFORE UPDATE ON JOURNAL FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le journal d’audit est en lecture seule.';
END$$
CREATE TRIGGER trg_journal_bd BEFORE DELETE ON JOURNAL FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le journal d’audit est en lecture seule.';
END$$

DELIMITER ;

-- #####################  03_vues_fonctions.sql  #####################
-- =====================================================================
-- 03_vues_fonctions.sql : vues de calcul, montant en lettres (EF-06),
--                         procédures métier (émission sans trou, conversion,
--                         avoir, duplication, expiration).
-- Principe : la base calcule, l'application affiche (levier 3).
-- =====================================================================
SET NAMES utf8mb4;
USE factures_devis;

-- ---------------------------------------------------------------------
-- A. VUES
-- ---------------------------------------------------------------------

-- Montant HT de chaque ligne, arrondi au franc (pas de décimales en FCFA).
--   fourniture / service : quantité x PU ; main-d'oeuvre : jours x personnes x PU (RG-10)
CREATE OR REPLACE VIEW v_lignes_montant AS
SELECT l.id_document, l.num_section, l.num_ligne, l.libelle_ligne, l.ref_article,
       a.nature_article,
       CASE WHEN a.nature_article = 'MAIN_OEUVRE'
            THEN ROUND(COALESCE(l.nb_jours,1) * COALESCE(l.nb_personnes,1) * l.pu_applique_ht, 0)
            ELSE ROUND(l.quantite * l.pu_applique_ht, 0)
       END AS montant_ht
FROM LIGNE l
JOIN ARTICLE a ON a.ref_article = l.ref_article;

-- Sous-totaux par section
CREATE OR REPLACE VIEW v_totaux_section AS
SELECT s.id_document, s.num_section, s.titre_section,
       COALESCE(SUM(m.montant_ht), 0) AS sous_total_ht
FROM SECTION s
LEFT JOIN v_lignes_montant m ON m.id_document = s.id_document AND m.num_section = s.num_section
GROUP BY s.id_document, s.num_section, s.titre_section;

-- Étape intermédiaire : HT brut, remise, net HT
CREATE OR REPLACE VIEW v_documents_base AS
SELECT d.id_document, d.numero, d.type_document, d.statut, d.exonere,
       t.taux AS taux_tva_applique,
       b.total_ht_brut,
       CASE WHEN COALESCE(d.taux_remise,0) > 0
            THEN ROUND(b.total_ht_brut * d.taux_remise / 100, 0)
            ELSE LEAST(COALESCE(d.montant_remise,0), b.total_ht_brut)
       END AS remise
FROM DOCUMENT d
JOIN TAUX_TVA t ON t.code_taux = d.code_taux
JOIN (SELECT dd.id_document, COALESCE(SUM(m.montant_ht), 0) AS total_ht_brut
        FROM DOCUMENT dd
        LEFT JOIN v_lignes_montant m ON m.id_document = dd.id_document
       GROUP BY dd.id_document) b ON b.id_document = d.id_document;

-- Totaux officiels d'un document (CT-01 : 765 000 ; 15 300 ; 749 700 ; 144 317 ; 894 017)
CREATE OR REPLACE VIEW v_totaux_document AS
SELECT id_document, numero, type_document, statut,
       total_ht_brut,
       remise,
       total_ht_brut - remise AS net_ht,
       taux_tva_applique,
       IF(exonere = 1, 0, ROUND((total_ht_brut - remise) * taux_tva_applique / 100, 0)) AS montant_tva,
       (total_ht_brut - remise)
         + IF(exonere = 1, 0, ROUND((total_ht_brut - remise) * taux_tva_applique / 100, 0)) AS total_ttc
FROM v_documents_base;

-- Reste à payer d'une facture (EF-12)
CREATE OR REPLACE VIEW v_reste_a_payer AS
SELECT f.id_document AS id_document_facture, d.numero, d.statut, d.code_client,
       tt.total_ttc,
       COALESCE(r.total_regle, 0) AS total_regle,
       CASE WHEN d.statut = 'ANNULEE_AVOIR' THEN 0
            ELSE tt.total_ttc - COALESCE(r.total_regle, 0) END AS reste_a_payer,
       f.date_echeance
FROM FACTURE f
JOIN DOCUMENT d ON d.id_document = f.id_document
JOIN v_totaux_document tt ON tt.id_document = f.id_document
LEFT JOIN (SELECT id_document_facture, SUM(montant) AS total_regle
             FROM REGLEMENT GROUP BY id_document_facture) r ON r.id_document_facture = f.id_document;

-- ---------------------------------------------------------------------
-- B. MONTANT EN LETTRES (EF-06, CT-02) — orthographe traditionnelle :
--    « quatre-vingt-quatorze », « vingt et un », « deux cents » / « deux cent mille »
-- ---------------------------------------------------------------------
DELIMITER $$

CREATE FUNCTION lettres_0_19(m INT) RETURNS VARCHAR(20) DETERMINISTIC
BEGIN
  RETURN ELT(m + 1, 'zéro','un','deux','trois','quatre','cinq','six','sept','huit','neuf',
                    'dix','onze','douze','treize','quatorze','quinze','seize',
                    'dix-sept','dix-huit','dix-neuf');
END$$

-- p_final = 1 : le nombre est en fin d'expression (ou devant « million »), donc
--               « quatre-vingts » prend son s ; 0 devant « mille » (« quatre-vingt mille »)
CREATE FUNCTION lettres_0_99(n INT, p_final TINYINT) RETURNS VARCHAR(60) DETERMINISTIC
BEGIN
  DECLARE d INT; DECLARE u INT; DECLARE base VARCHAR(20);
  IF n < 20 THEN RETURN lettres_0_19(n); END IF;
  SET d = n DIV 10; SET u = n MOD 10;
  IF d <= 6 THEN
    SET base = ELT(d - 1, 'vingt','trente','quarante','cinquante','soixante');
    IF u = 0 THEN RETURN base; END IF;
    IF u = 1 THEN RETURN CONCAT(base, ' et un'); END IF;
    RETURN CONCAT(base, '-', lettres_0_19(u));
  ELSEIF d = 7 THEN
    IF u = 1 THEN RETURN 'soixante et onze'; END IF;
    RETURN CONCAT('soixante-', lettres_0_19(10 + u));
  ELSEIF d = 8 THEN
    IF u = 0 THEN RETURN IF(p_final = 1, 'quatre-vingts', 'quatre-vingt'); END IF;
    RETURN CONCAT('quatre-vingt-', lettres_0_19(u));
  END IF;
  RETURN CONCAT('quatre-vingt-', lettres_0_19(10 + u));   -- 90 à 99
END$$

CREATE FUNCTION lettres_0_999(n INT, p_final TINYINT) RETURNS VARCHAR(100) DETERMINISTIC
BEGIN
  DECLARE h INT; DECLARE r INT; DECLARE s VARCHAR(100);
  SET h = n DIV 100; SET r = n MOD 100;
  IF h = 0 THEN RETURN lettres_0_99(r, p_final); END IF;
  IF h = 1 THEN SET s = 'cent'; ELSE SET s = CONCAT(lettres_0_19(h), ' cent'); END IF;
  IF r = 0 THEN
    IF h > 1 AND p_final = 1 THEN SET s = CONCAT(s, 's'); END IF;
    RETURN s;
  END IF;
  RETURN CONCAT(s, ' ', lettres_0_99(r, p_final));
END$$

CREATE FUNCTION montant_en_lettres(p_montant BIGINT) RETURNS VARCHAR(255) DETERMINISTIC
BEGIN
  DECLARE n BIGINT; DECLARE g_mds INT; DECLARE g_mil INT; DECLARE g_mille INT; DECLARE g_reste INT;
  DECLARE s VARCHAR(255) DEFAULT '';
  IF p_montant IS NULL THEN RETURN NULL; END IF;
  IF p_montant = 0 THEN RETURN 'Zéro franc CFA'; END IF;
  SET n = ABS(p_montant);
  SET g_mds   = n DIV 1000000000;
  SET g_mil   = (n DIV 1000000) MOD 1000;
  SET g_mille = (n DIV 1000) MOD 1000;
  SET g_reste = n MOD 1000;
  IF g_mds > 0 THEN
    SET s = CONCAT(lettres_0_999(g_mds, 1), IF(g_mds = 1, ' milliard', ' milliards'));
  END IF;
  IF g_mil > 0 THEN
    SET s = CONCAT(s, IF(s = '', '', ' '), lettres_0_999(g_mil, 1), IF(g_mil = 1, ' million', ' millions'));
  END IF;
  IF g_mille > 0 THEN
    SET s = CONCAT(s, IF(s = '', '', ' '), IF(g_mille = 1, 'mille', CONCAT(lettres_0_999(g_mille, 0), ' mille')));
  END IF;
  IF g_reste > 0 THEN
    SET s = CONCAT(s, IF(s = '', '', ' '), lettres_0_999(g_reste, 1));
  END IF;
  IF n MOD 1000000 = 0 THEN SET s = CONCAT(s, ' de'); END IF;
  SET s = CONCAT(s, IF(n = 1, ' franc CFA', ' francs CFA'));
  IF p_montant < 0 THEN SET s = CONCAT('moins ', s); END IF;
  RETURN CONCAT(UPPER(LEFT(s, 1)), SUBSTRING(s, 2));
END$$

-- ---------------------------------------------------------------------
-- C. PROCÉDURES MÉTIER
-- ---------------------------------------------------------------------

-- Émission : numéro consécutif sans trou (EF-07, EBD-05, CT-06).
-- Le verrou sur la ligne du COMPTEUR est tenu jusqu'au COMMIT : deux sessions
-- simultanées sont sérialisées, et un ROLLBACK ne consomme aucun numéro.
CREATE PROCEDURE emettre_document(IN p_id_document INT, IN p_id_utilisateur INT, OUT p_numero VARCHAR(50))
BEGIN
  DECLARE v_type VARCHAR(20); DECLARE v_statut VARCHAR(30);
  DECLARE v_annee INT; DECLARE v_n INT; DECLARE v_prefixe VARCHAR(3); DECLARE v_nb INT;
  DECLARE v_new_statut VARCHAR(30); DECLARE v_role VARCHAR(50); DECLARE v_actif TINYINT;
  DECLARE v_id_facture INT; DECLARE v_ttc_avoir DECIMAL(15,2); DECLARE v_ttc_fact DECIMAL(15,2);
  DECLARE v_deja_avoir DECIMAL(15,2);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT type_document, statut INTO v_type, v_statut
    FROM DOCUMENT WHERE id_document = p_id_document FOR UPDATE;
  IF v_type IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document introuvable.';
  END IF;
  IF v_statut <> 'BROUILLON' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce document est déjà émis.';
  END IF;
  SELECT role, actif INTO v_role, v_actif FROM UTILISATEUR WHERE id_utilisateur = p_id_utilisateur;
  IF v_role IS NULL OR v_actif = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Utilisateur inconnu ou désactivé.';
  END IF;
  IF v_type IN ('FACTURE','AVOIR') AND v_role = 'COMMERCIAL' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Votre rôle ne permet pas d’émettre une facture ou un avoir.';
  END IF;
  SELECT COUNT(*) INTO v_nb FROM LIGNE WHERE id_document = p_id_document;
  IF v_nb = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un document sans aucune ligne ne peut pas être émis.';
  END IF;

  -- un avoir ne peut pas dépasser le montant restant à créditer de sa facture
  IF v_type = 'AVOIR' THEN
    SELECT id_document_facture INTO v_id_facture FROM AVOIR WHERE id_document = p_id_document;
    SELECT total_ttc INTO v_ttc_avoir FROM v_totaux_document WHERE id_document = p_id_document;
    SELECT total_ttc INTO v_ttc_fact  FROM v_totaux_document WHERE id_document = v_id_facture;
    SELECT COALESCE(SUM(t.total_ttc), 0) INTO v_deja_avoir
      FROM AVOIR a JOIN DOCUMENT d ON d.id_document = a.id_document AND d.statut = 'EMIS'
      JOIN v_totaux_document t ON t.id_document = a.id_document
     WHERE a.id_document_facture = v_id_facture;
    IF v_deja_avoir + v_ttc_avoir > v_ttc_fact THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cet avoir dépasse le montant restant à créditer sur la facture.';
    END IF;
  END IF;

  SET v_annee   = YEAR(CURDATE());
  SET v_prefixe = CASE v_type WHEN 'DEVIS' THEN 'DEV' WHEN 'FACTURE' THEN 'FAC' ELSE 'AV' END;
  INSERT IGNORE INTO COMPTEUR (type_document, annee, derniere_valeur) VALUES (v_type, v_annee, 0);
  SELECT derniere_valeur INTO v_n FROM COMPTEUR
   WHERE type_document = v_type AND annee = v_annee FOR UPDATE;
  SET v_n = v_n + 1;
  UPDATE COMPTEUR SET derniere_valeur = v_n WHERE type_document = v_type AND annee = v_annee;

  SET p_numero = CONCAT(v_prefixe, '-', v_annee, '-', LPAD(v_n, 4, '0'));
  SET v_new_statut = CASE v_type WHEN 'DEVIS' THEN 'ENVOYE' WHEN 'FACTURE' THEN 'EMISE' ELSE 'EMIS' END;
  UPDATE DOCUMENT SET numero = p_numero, date_emission = CURDATE(), statut = v_new_statut
   WHERE id_document = p_id_document;

  -- un avoir qui solde la facture l'annule (cycle de vie RG-12)
  IF v_type = 'AVOIR' AND v_deja_avoir + v_ttc_avoir = v_ttc_fact THEN
    UPDATE DOCUMENT SET statut = 'ANNULEE_AVOIR' WHERE id_document = v_id_facture;
  END IF;

  INSERT INTO JOURNAL (action, table_cible, id_cible, detail, id_utilisateur)
  VALUES ('EMISSION', 'DOCUMENT', p_numero, CONCAT('Émission du document ', p_numero), p_id_utilisateur);
  COMMIT;
END$$

-- Conversion devis ACCEPTE -> facture BROUILLON, sans ressaisie (EF-10, RG-13)
CREATE PROCEDURE convertir_devis_en_facture(IN p_id_devis INT, IN p_id_utilisateur INT, OUT p_id_facture INT)
BEGIN
  DECLARE v_statut VARCHAR(30); DECLARE v_type VARCHAR(20); DECLARE v_nb INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT type_document, statut INTO v_type, v_statut FROM DOCUMENT WHERE id_document = p_id_devis FOR UPDATE;
  IF v_type IS NULL OR v_type <> 'DEVIS' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un devis peut être converti en facture.';
  END IF;
  IF v_statut <> 'ACCEPTE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un devis accepté peut être converti en facture.';
  END IF;
  SELECT COUNT(*) INTO v_nb FROM FACTURE f JOIN DOCUMENT d ON d.id_document = f.id_document
   WHERE f.id_document_devis = p_id_devis AND d.statut <> 'ANNULEE_AVOIR';
  IF v_nb > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce devis a déjà été converti en facture.';
  END IF;

  INSERT INTO DOCUMENT (type_document, statut, taux_remise, montant_remise, exonere, motif_exoneration,
                        id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution)
  SELECT 'FACTURE', 'BROUILLON', taux_remise, montant_remise, exonere, motif_exoneration,
         p_id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution
    FROM DOCUMENT WHERE id_document = p_id_devis;
  SET p_id_facture = LAST_INSERT_ID();

  INSERT INTO FACTURE (id_document, date_echeance, id_document_devis)
  VALUES (p_id_facture, DATE_ADD(CURDATE(), INTERVAL 30 DAY), p_id_devis);
  INSERT INTO SECTION (id_document, num_section, titre_section)
  SELECT p_id_facture, num_section, titre_section FROM SECTION WHERE id_document = p_id_devis;
  INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT p_id_facture, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article
    FROM LIGNE WHERE id_document = p_id_devis;

  INSERT INTO JOURNAL (action, table_cible, id_cible, detail, id_utilisateur)
  VALUES ('CONVERSION', 'DOCUMENT', CAST(p_id_facture AS CHAR), CONCAT('Devis ', p_id_devis, ' converti en facture brouillon'), p_id_utilisateur);
  COMMIT;
END$$

-- Avoir total en brouillon, lignes pré-remplies depuis la facture (EF-11) ;
-- l'application peut ensuite réduire les lignes avant émission.
CREATE PROCEDURE creer_avoir(IN p_id_facture INT, IN p_motif VARCHAR(255), IN p_id_utilisateur INT, OUT p_id_avoir INT)
BEGIN
  DECLARE v_type VARCHAR(20); DECLARE v_statut VARCHAR(30);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT type_document, statut INTO v_type, v_statut FROM DOCUMENT WHERE id_document = p_id_facture FOR UPDATE;
  IF v_type IS NULL OR v_type <> 'FACTURE' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un avoir se rattache à une facture.';
  END IF;
  IF v_statut NOT IN ('EMISE','PART_PAYEE','PAYEE') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cette facture n’est pas dans un état permettant un avoir.';
  END IF;
  IF p_motif IS NULL OR TRIM(p_motif) = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Le motif de l’avoir est obligatoire.';
  END IF;

  INSERT INTO DOCUMENT (type_document, statut, taux_remise, montant_remise, exonere, motif_exoneration,
                        id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution)
  SELECT 'AVOIR', 'BROUILLON', taux_remise, montant_remise, exonere, motif_exoneration,
         p_id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution
    FROM DOCUMENT WHERE id_document = p_id_facture;
  SET p_id_avoir = LAST_INSERT_ID();

  INSERT INTO AVOIR (id_document, motif_avoir, id_document_facture) VALUES (p_id_avoir, p_motif, p_id_facture);
  INSERT INTO SECTION (id_document, num_section, titre_section)
  SELECT p_id_avoir, num_section, titre_section FROM SECTION WHERE id_document = p_id_facture;
  INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT p_id_avoir, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article
    FROM LIGNE WHERE id_document = p_id_facture;

  INSERT INTO JOURNAL (action, table_cible, id_cible, detail, id_utilisateur)
  VALUES ('CREATION_AVOIR', 'DOCUMENT', CAST(p_id_avoir AS CHAR), CONCAT('Avoir brouillon pour la facture ', p_id_facture), p_id_utilisateur);
  COMMIT;
END$$

-- Duplication d'un devis en nouveau brouillon (EF-13) : sans numéro, lignes identiques
CREATE PROCEDURE dupliquer_devis(IN p_id_devis INT, IN p_id_utilisateur INT, OUT p_id_nouveau INT)
BEGIN
  DECLARE v_type VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT type_document INTO v_type FROM DOCUMENT WHERE id_document = p_id_devis;
  IF v_type IS NULL OR v_type <> 'DEVIS' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un devis peut être dupliqué.';
  END IF;

  INSERT INTO DOCUMENT (type_document, statut, taux_remise, montant_remise, exonere, motif_exoneration,
                        id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution)
  SELECT 'DEVIS', 'BROUILLON', taux_remise, montant_remise, exonere, motif_exoneration,
         p_id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution
    FROM DOCUMENT WHERE id_document = p_id_devis;
  SET p_id_nouveau = LAST_INSERT_ID();

  INSERT INTO DEVIS (id_document, duree_validite_jours)
  SELECT p_id_nouveau, duree_validite_jours FROM DEVIS WHERE id_document = p_id_devis;
  INSERT INTO SECTION (id_document, num_section, titre_section)
  SELECT p_id_nouveau, num_section, titre_section FROM SECTION WHERE id_document = p_id_devis;
  INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article)
  SELECT p_id_nouveau, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article
    FROM LIGNE WHERE id_document = p_id_devis;

  INSERT INTO JOURNAL (action, table_cible, id_cible, detail, id_utilisateur)
  VALUES ('DUPLICATION', 'DOCUMENT', CAST(p_id_nouveau AS CHAR), CONCAT('Duplication du devis ', p_id_devis), p_id_utilisateur);
  COMMIT;
END$$

-- Expiration automatique des devis ENVOYE dont la validité est dépassée (RG-11)
CREATE PROCEDURE expirer_devis(IN p_id_utilisateur INT, OUT p_nb INT)
BEGIN
  UPDATE DOCUMENT d JOIN DEVIS v ON v.id_document = d.id_document
     SET d.statut = 'EXPIRE'
   WHERE d.statut = 'ENVOYE' AND DATE_ADD(d.date_emission, INTERVAL v.duree_validite_jours DAY) < CURDATE();
  SET p_nb = ROW_COUNT();
  IF p_nb > 0 THEN
    INSERT INTO JOURNAL (action, table_cible, id_cible, detail, id_utilisateur)
    VALUES ('EXPIRATION', 'DOCUMENT', 'DEVIS', CONCAT(p_nb, ' devis expiré(s)'), p_id_utilisateur);
  END IF;
END$$

DELIMITER ;

-- Événement quotidien (actif si le planificateur est activé : SET GLOBAL event_scheduler = ON)
CREATE EVENT IF NOT EXISTS ev_expirer_devis
  ON SCHEDULE EVERY 1 DAY STARTS (CURRENT_DATE + INTERVAL 1 DAY + INTERVAL 1 HOUR)
  DO CALL expirer_devis(1, @nb_expires);

-- #####################  04_donnees_test.sql  #####################
-- =====================================================================
-- 04_donnees_test.sql : jeu d'essai FICTIF (EBD-12) — fichier généré
-- Volumes : 3 utilisateurs, 25 clients, 8 familles, 80 articles, 30 devis,
--           18 factures + 2 avoirs (= 20 documents), 25 règlements.
-- Le devis n°1 est le cas de test CT-01 (TTC = 894 017).
-- Les documents sont créés en BROUILLON puis émis par UPDATE : les numéros
-- sont posés ici pour dater les données ; le COMPTEUR est aligné à la fin.
-- Mots de passe de démonstration (fictifs) : admin / Admin@2026,
--   commercial / Commercial@2026, comptable / Comptable@2026
-- =====================================================================
SET NAMES utf8mb4;
USE factures_devis;

INSERT INTO UTILISATEUR (id_utilisateur, login, nom_utilisateur, hash_mot_de_passe, role, actif) VALUES
(1,'admin','Administrateur (démo)','$2b$10$Zw5FPYI5T4WTir0GUSAgXOsahl3BBwXNWfP5wMabJVWQ4agZLCfF2','ADMIN',1),
(2,'commercial','M. Commercial (démo)','$2b$10$/HmDP0XPWoPzkgR2l/EAJ.bI7i6WPlRqqI5iCR89CIjkg.1/h0.zG','COMMERCIAL',1),
(3,'comptable','Mme Comptable (démo)','$2b$10$UmyRxTtCaBWf7sAvfTW0m.5KnUT5FAMbma3AIpM8u9v8uk4LtqAGS','COMPTABLE',1);

INSERT INTO ENTREPRISE (raison_sociale, sigle, niu, rccm, coordonnees, banque_et_rib, conditions, logo, cachet, signature) VALUES
('Etherio SARL','ETHERIO','M012600000000A (fictif)','RC/YAO/2026/B/0000 (fictif)','Avenue Kennedy, Bastos, Yaoundé – BP 0000 Yaoundé – Tél : +237 600 00 00 00 – contact@etherio.example','Banque fictive – RIB 00000 00000 00000000000 00 – Mobile Money : 600 00 00 00 (fictif)','Paiement à 30 jours à compter de la date d’émission. Pénalité de retard : 1,5 % par mois. Document pédagogique : données strictement fictives.','assets/identite/logo.png','assets/identite/cachet.png','assets/identite/signature.png');

INSERT INTO TAUX_TVA (code_taux, libelle_taux, taux, date_effet) VALUES ('TVA_19_25','TVA normale 19,25 %',19.25,'2020-01-01'),('TVA_0','TVA nulle (exonération)',0.00,'2020-01-01');

INSERT INTO UNITE (code_unite, libelle_unite) VALUES ('U','Unité'),('M','Mètre'),('RQ','Rouleau'),('JR','Jour'),('FF','Forfait'),('MOIS','Mois'),('LOT','Lot');

INSERT INTO FAMILLE (code_famille, libelle_famille) VALUES ('FAM-ELE','Appareillage électrique'),('FAM-CAB','Câbles et connectique'),('FAM-RES','Équipements réseau'),('FAM-RAD','Radio et faisceaux hertziens'),('FAM-ENE','Énergie et protection'),('FAM-OUT','Outillage et consommables'),('FAM-MOE','Main-d’œuvre'),('FAM-SRV','Services et maintenance');

INSERT INTO ARTICLE (ref_article, designation, nature_article, prix_catalogue_ht, code_unite, code_famille) VALUES
('ART-001','Disjoncteur DPN 16A','FOURNITURE',4500,'U','FAM-ELE'),
('ART-002','Câble TH 2,5 mm²','FOURNITURE',25000,'RQ','FAM-CAB'),
('ART-003','Interrupteur va-et-vient','FOURNITURE',1500,'U','FAM-ELE'),
('ART-004','Prise de courant 2P+T','FOURNITURE',1500,'U','FAM-ELE'),
('ART-005','Piquet de terre 2 m','FOURNITURE',20000,'U','FAM-ENE'),
('ART-006','Saignées et passage des gaines','MAIN_OEUVRE',10000,'JR','FAM-MOE'),
('ART-007','Pose, câblage, mise en service','MAIN_OEUVRE',12500,'JR','FAM-MOE'),
('ART-008','Disjoncteur DPN 10A','FOURNITURE',4000,'U','FAM-ELE'),
('ART-009','Disjoncteur DPN 20A','FOURNITURE',5000,'U','FAM-ELE'),
('ART-010','Disjoncteur différentiel 30 mA 25A','FOURNITURE',18500,'U','FAM-ELE'),
('ART-011','Interrupteur simple allumage','FOURNITURE',1200,'U','FAM-ELE'),
('ART-012','Prise RJ45 murale Cat6','FOURNITURE',3500,'U','FAM-ELE'),
('ART-013','Coffret électrique 12 modules','FOURNITURE',22000,'U','FAM-ELE'),
('ART-014','Parafoudre type 2','FOURNITURE',45000,'U','FAM-ELE'),
('ART-015','Contacteur 25A','FOURNITURE',12000,'U','FAM-ELE'),
('ART-016','Tableau de répartition 24 modules','FOURNITURE',38000,'U','FAM-ELE'),
('ART-017','Câble TH 1,5 mm²','FOURNITURE',18000,'RQ','FAM-CAB'),
('ART-018','Câble U1000 R2V 3x6 mm²','FOURNITURE',2800,'M','FAM-CAB'),
('ART-019','Câble UTP Cat6 (305 m)','FOURNITURE',85000,'RQ','FAM-CAB'),
('ART-020','Câble coaxial RG6','FOURNITURE',450,'M','FAM-CAB'),
('ART-021','Câble fibre optique monomode 12 fibres','FOURNITURE',1800,'M','FAM-CAB'),
('ART-022','Jarretière optique SC/LC 3 m','FOURNITURE',6500,'U','FAM-CAB'),
('ART-023','Connecteurs RJ45 Cat6 (lot de 100)','FOURNITURE',15000,'LOT','FAM-CAB'),
('ART-024','Gaine ICTA 20 mm','FOURNITURE',350,'M','FAM-CAB'),
('ART-025','Goulotte 40x25 mm (2 m)','FOURNITURE',2800,'U','FAM-CAB'),
('ART-026','Panneau de brassage 24 ports','FOURNITURE',32000,'U','FAM-CAB'),
('ART-027','Cordon de brassage RJ45 1 m','FOURNITURE',1800,'U','FAM-CAB'),
('ART-028','Boîtier de raccordement optique','FOURNITURE',17500,'U','FAM-CAB'),
('ART-029','Chemin de câbles 100 mm (3 m)','FOURNITURE',9500,'U','FAM-CAB'),
('ART-030','Routeur professionnel 4 ports','FOURNITURE',185000,'U','FAM-RES'),
('ART-031','Switch 24 ports PoE','FOURNITURE',245000,'U','FAM-RES'),
('ART-032','Switch 8 ports non manageable','FOURNITURE',35000,'U','FAM-RES'),
('ART-033','Point d’accès Wi-Fi 6 intérieur','FOURNITURE',95000,'U','FAM-RES'),
('ART-034','Point d’accès Wi-Fi extérieur','FOURNITURE',135000,'U','FAM-RES'),
('ART-035','Pare-feu matériel','FOURNITURE',350000,'U','FAM-RES'),
('ART-036','Modem 4G LTE','FOURNITURE',45000,'U','FAM-RES'),
('ART-037','Serveur rack 1U','FOURNITURE',650000,'U','FAM-RES'),
('ART-038','Baie 19 pouces 12U','FOURNITURE',120000,'U','FAM-RES'),
('ART-039','Convertisseur de média fibre','FOURNITURE',28000,'U','FAM-RES'),
('ART-040','Téléphone IP','FOURNITURE',65000,'U','FAM-RES'),
('ART-041','Passerelle VoIP 8 ports','FOURNITURE',140000,'U','FAM-RES'),
('ART-042','Antenne sectorielle 5 GHz','FOURNITURE',120000,'U','FAM-RAD'),
('ART-043','Liaison radio point à point 5 GHz (paire)','FOURNITURE',380000,'LOT','FAM-RAD'),
('ART-044','Antenne parabolique 60 cm','FOURNITURE',85000,'U','FAM-RAD'),
('ART-045','Mât télescopique 6 m','FOURNITURE',150000,'U','FAM-RAD'),
('ART-046','Pylône haubané 24 m','FOURNITURE',2500000,'U','FAM-RAD'),
('ART-047','Kit de mise à la terre de pylône','FOURNITURE',75000,'U','FAM-RAD'),
('ART-048','Câble feeder 1/2 pouce','FOURNITURE',3200,'M','FAM-RAD'),
('ART-049','Connecteur N mâle','FOURNITURE',4500,'U','FAM-RAD'),
('ART-050','Parafoudre coaxial','FOURNITURE',22000,'U','FAM-RAD'),
('ART-051','Onduleur 1 kVA','FOURNITURE',95000,'U','FAM-ENE'),
('ART-052','Onduleur 3 kVA','FOURNITURE',280000,'U','FAM-ENE'),
('ART-053','Batterie 12 V 100 Ah','FOURNITURE',115000,'U','FAM-ENE'),
('ART-054','Régulateur solaire 30 A','FOURNITURE',45000,'U','FAM-ENE'),
('ART-055','Panneau solaire 300 W','FOURNITURE',105000,'U','FAM-ENE'),
('ART-056','Groupe électrogène 10 kVA','FOURNITURE',1850000,'U','FAM-ENE'),
('ART-057','Câble de terre nu 25 mm²','FOURNITURE',1500,'M','FAM-ENE'),
('ART-058','Barrette de coupure de terre','FOURNITURE',8500,'U','FAM-ENE'),
('ART-059','Colliers de serrage (sachet de 100)','FOURNITURE',2500,'LOT','FAM-OUT'),
('ART-060','Chevilles et vis (boîte)','FOURNITURE',3500,'LOT','FAM-OUT'),
('ART-061','Ruban isolant','FOURNITURE',600,'U','FAM-OUT'),
('ART-062','Étiquettes de câbles (lot)','FOURNITURE',5000,'LOT','FAM-OUT'),
('ART-063','Gaines thermorétractables (lot)','FOURNITURE',4000,'LOT','FAM-OUT'),
('ART-064','Presse-étoupe PG21','FOURNITURE',900,'U','FAM-OUT'),
('ART-065','Technicien réseau (jour)','MAIN_OEUVRE',25000,'JR','FAM-MOE'),
('ART-066','Ingénieur télécom (jour)','MAIN_OEUVRE',60000,'JR','FAM-MOE'),
('ART-067','Tirage de câble fibre optique','MAIN_OEUVRE',30000,'JR','FAM-MOE'),
('ART-068','Soudure de fibre optique','MAIN_OEUVRE',35000,'JR','FAM-MOE'),
('ART-069','Installation d’antenne en hauteur','MAIN_OEUVRE',40000,'JR','FAM-MOE'),
('ART-070','Recette et tests de liaison','MAIN_OEUVRE',20000,'JR','FAM-MOE'),
('ART-071','Formation des utilisateurs','MAIN_OEUVRE',45000,'JR','FAM-MOE'),
('ART-072','Audit de site radio','SERVICE',150000,'FF','FAM-SRV'),
('ART-073','Étude de couverture Wi-Fi','SERVICE',120000,'FF','FAM-SRV'),
('ART-074','Maintenance préventive mensuelle','SERVICE',75000,'MOIS','FAM-SRV'),
('ART-075','Supervision réseau (abonnement)','SERVICE',35000,'MOIS','FAM-SRV'),
('ART-076','Hébergement de baie en salle technique','SERVICE',90000,'MOIS','FAM-SRV'),
('ART-077','Configuration de routeur','SERVICE',50000,'FF','FAM-SRV'),
('ART-078','Mise en service de VPN','SERVICE',80000,'FF','FAM-SRV'),
('ART-079','Extension de garantie 12 mois','SERVICE',60000,'FF','FAM-SRV'),
('ART-080','Transport et logistique','SERVICE',25000,'FF','FAM-SRV');

INSERT INTO CLIENT (code_client, type_client, nom_client, niu_client, telephone, email, archive) VALUES
('CLI-0001','PERSONNE_MORALE','Mboa Télécom SA','M012500000001A','651 00 01 07','contact01@client.example',0),
('CLI-0002','PERSONNE_MORALE','Hôtel Beau Séjour SARL','M012500000002A','652 00 02 14','contact02@client.example',0),
('CLI-0003','PERSONNE_MORALE','Clinique Sainte Espérance','M012500000003A','653 00 03 21','contact03@client.example',0),
('CLI-0004','PERSONNE_MORALE','École Supérieure Horizon','M012500000004A','654 00 04 28','contact04@client.example',0),
('CLI-0005','PERSONNE_MORALE','Pharmacie du Carrefour','M012500000005A','655 00 05 35','contact05@client.example',0),
('CLI-0006','PERSONNE_MORALE','Société fictive SARL','M012500000006A','656 00 06 42','contact06@client.example',0),
('CLI-0007','PERSONNE_MORALE','Supermarché Mvog-Mbi SARL','M012500000007A','657 00 07 49','contact07@client.example',0),
('CLI-0008','PERSONNE_MORALE','Brasserie Les Palmiers SA','M012500000008A','658 00 08 56','contact08@client.example',0),
('CLI-0009','PERSONNE_MORALE','Cabinet Notarial Ekani','M012500000009A','659 00 09 63','contact09@client.example',0),
('CLI-0010','PERSONNE_MORALE','Imprimerie Moderne SARL','M012500000010A','660 00 10 70','contact10@client.example',0),
('CLI-0011','PERSONNE_MORALE','Transports Express Kribi','M012500000011A','661 00 11 77','contact11@client.example',0),
('CLI-0012','PERSONNE_MORALE','Lycée Bilingue Excellence','M012500000012A','662 00 12 84','contact12@client.example',0),
('CLI-0013','PERSONNE_MORALE','Ferme Avicole du Centre','M012500000013A','663 00 13 91','contact13@client.example',0),
('CLI-0014','PERSONNE_MORALE','Cybercafé Connect Plus','M012500000014A','664 00 14 98','contact14@client.example',0),
('CLI-0015','PERSONNE_MORALE','Mairie fictive de Mbankomo','M012500000015A','665 00 15 05','contact15@client.example',0),
('CLI-0016','PERSONNE_MORALE','Agence Immobilière Piolo','M012500000016A','666 00 16 12','contact16@client.example',0),
('CLI-0017','PERSONNE_MORALE','Garage Auto Sécurité','M012500000017A','667 00 17 19','contact17@client.example',0),
('CLI-0018','PERSONNE_MORALE','Coopérative Agricole du Nkam','M012500000018A','668 00 18 26','contact18@client.example',0),
('CLI-0019','PERSONNE_PHYSIQUE','Jean-Paul Essomba',NULL,'669 00 19 33','contact19@client.example',0),
('CLI-0020','PERSONNE_PHYSIQUE','Mireille Tchakounté',NULL,'670 00 20 40','contact20@client.example',0),
('CLI-0021','PERSONNE_PHYSIQUE','Patrick Ndzana',NULL,'671 00 21 47','contact21@client.example',0),
('CLI-0022','PERSONNE_PHYSIQUE','Aïcha Bello',NULL,'672 00 22 54','contact22@client.example',0),
('CLI-0023','PERSONNE_PHYSIQUE','Serge Fotso',NULL,'673 00 23 61','contact23@client.example',0),
('CLI-0024','PERSONNE_PHYSIQUE','Nadège Biyong',NULL,'674 00 24 68','contact24@client.example',0),
('CLI-0025','PERSONNE_PHYSIQUE','Rodrigue Kamga',NULL,'675 00 25 75','contact25@client.example',0);

INSERT INTO ADRESSE (id_adresse, nature_adresse, rue, quartier, ville, boite_postale, code_client) VALUES
(1,'SIEGE','Rue 101','Bastos','Yaoundé','BP 1001','CLI-0001'),
(2,'SIEGE','Rue 102','Mvan','Yaoundé','BP 1002','CLI-0002'),
(3,'SIEGE','Rue 103','Biyem-Assi','Yaoundé','BP 1003','CLI-0003'),
(4,'SIEGE','Rue 104','Akwa','Douala','BP 1004','CLI-0004'),
(5,'SIEGE','Rue 105','Bonanjo','Douala','BP 1005','CLI-0005'),
(6,'SIEGE','Rue 106','Mendong','Yaoundé','BP 1006','CLI-0006'),
(7,'SIEGE','Rue 107','Bastos','Yaoundé','BP 1007','CLI-0007'),
(8,'SIEGE','Rue 108','Bonapriso','Douala','BP 1008','CLI-0008'),
(9,'SIEGE','Rue 109','Essos','Yaoundé','BP 1009','CLI-0009'),
(10,'SIEGE','Rue 110','Centre-ville','Kribi','BP 1010','CLI-0010'),
(11,'SIEGE','Rue 111','Tamdja','Bafoussam','BP 1011','CLI-0011'),
(12,'SIEGE','Rue 112','Odza','Yaoundé','BP 1012','CLI-0012'),
(13,'SIEGE','Rue 113','Bonamoussadi','Douala','BP 1013','CLI-0013'),
(14,'SIEGE','Rue 114','Bastos','Yaoundé','BP 1014','CLI-0014'),
(15,'SIEGE','Rue 115','Mvan','Yaoundé','BP 1015','CLI-0015'),
(16,'SIEGE','Rue 116','Biyem-Assi','Yaoundé','BP 1016','CLI-0016'),
(17,'SIEGE','Rue 117','Akwa','Douala','BP 1017','CLI-0017'),
(18,'SIEGE','Rue 118','Bonanjo','Douala','BP 1018','CLI-0018'),
(19,'SIEGE','Rue 119','Mendong','Yaoundé','BP 1019','CLI-0019'),
(20,'SIEGE','Rue 120','Nlongkak','Yaoundé','BP 1020','CLI-0020'),
(21,'SIEGE','Rue 121','Bonapriso','Douala','BP 1021','CLI-0021'),
(22,'SIEGE','Rue 122','Essos','Yaoundé','BP 1022','CLI-0022'),
(23,'SIEGE','Rue 123','Centre-ville','Kribi','BP 1023','CLI-0023'),
(24,'SIEGE','Rue 124','Tamdja','Bafoussam','BP 1024','CLI-0024'),
(25,'SIEGE','Rue 125','Odza','Yaoundé','BP 1025','CLI-0025'),
(26,'CHANTIER','Chantier 1, route principale','Mendong','Yaoundé',NULL,'CLI-0001'),
(27,'CHANTIER','Chantier 2, route principale','Nlongkak','Yaoundé',NULL,'CLI-0002'),
(28,'CHANTIER','Chantier 4, route principale','Essos','Yaoundé',NULL,'CLI-0004'),
(29,'CHANTIER','Chantier 5, route principale','Centre-ville','Kribi',NULL,'CLI-0005'),
(30,'CHANTIER','Chantier 7, route principale','Mvan','Yaoundé',NULL,'CLI-0007'),
(31,'CHANTIER','Chantier 8, route principale','Bonamoussadi','Douala',NULL,'CLI-0008'),
(32,'CHANTIER','Chantier 10, route principale','Mvan','Yaoundé',NULL,'CLI-0010'),
(33,'CHANTIER','Chantier 11, route principale','Biyem-Assi','Yaoundé',NULL,'CLI-0011'),
(34,'CHANTIER','Chantier 13, route principale','Bonanjo','Douala',NULL,'CLI-0013'),
(35,'CHANTIER','Chantier 14, route principale','Mendong','Yaoundé',NULL,'CLI-0014'),
(36,'CHANTIER','Chantier 16, route principale','Bonapriso','Douala',NULL,'CLI-0016'),
(37,'CHANTIER','Chantier 17, route principale','Essos','Yaoundé',NULL,'CLI-0017'),
(38,'CHANTIER','Chantier 19, route principale','Tamdja','Bafoussam',NULL,'CLI-0019'),
(39,'CHANTIER','Chantier 20, route principale','Odza','Yaoundé',NULL,'CLI-0020'),
(40,'CHANTIER','Chantier 22, route principale','Bastos','Yaoundé',NULL,'CLI-0022'),
(41,'CHANTIER','Chantier 23, route principale','Mvan','Yaoundé',NULL,'CLI-0023'),
(42,'CHANTIER','Chantier 25, route principale','Akwa','Douala',NULL,'CLI-0025');

-- ---------- DEVIS (1 à 30) ----------
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (1,'DEVIS','BROUILLON','2026-09-14 09:00:00',2,0,0,NULL,2,'TVA_19_25','CLI-0007',7,30);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (1,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (1,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(1,1,1,'Disjoncteur DPN 16A',13,NULL,NULL,4500,'ART-001'),
(1,1,2,'Câble TH 2,5 mm²',9,NULL,NULL,25000,'ART-002'),
(1,1,3,'Interrupteur va-et-vient',23,NULL,NULL,1500,'ART-003'),
(1,1,4,'Prise de courant 2P+T',28,NULL,NULL,1500,'ART-004'),
(1,1,5,'Piquet de terre 2 m',4,NULL,NULL,20000,'ART-005');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (1,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(1,2,1,'Saignées et passage des gaines',1,5,3,10000,'ART-006'),
(1,2,2,'Pose, câblage, mise en service',1,7,2,12500,'ART-007');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (2,'DEVIS','BROUILLON','2026-09-17 09:00:00',2,0,0,NULL,2,'TVA_19_25','CLI-0018',18,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (2,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (2,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(2,1,1,'Colliers de serrage (sachet de 100)',29,NULL,NULL,2500,'ART-059'),
(2,1,2,'Câble TH 1,5 mm²',20,NULL,NULL,18000,'ART-017');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (2,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(2,2,1,'Formation des utilisateurs',1,10,4,45000,'ART-071'),
(2,2,2,'Recette et tests de liaison',1,4,1,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (3,'DEVIS','BROUILLON','2026-09-20 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0025',25,42);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (3,45);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (3,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(3,1,1,'Panneau solaire 300 W',3,NULL,NULL,105000,'ART-055'),
(3,1,2,'Chevilles et vis (boîte)',16,NULL,NULL,3500,'ART-060');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (3,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(3,2,1,'Ingénieur télécom (jour)',1,5,3,60000,'ART-066'),
(3,2,2,'Installation d’antenne en hauteur',1,6,4,40000,'ART-069');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (4,'DEVIS','BROUILLON','2026-09-23 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0007',7,30);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (4,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (4,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(4,1,1,'Disjoncteur DPN 10A',10,NULL,NULL,4000,'ART-008'),
(4,1,2,'Baie 19 pouces 12U',2,NULL,NULL,120000,'ART-038'),
(4,1,3,'Serveur rack 1U',1,NULL,NULL,650000,'ART-037'),
(4,1,4,'Câble fibre optique monomode 12 fibres',29,NULL,NULL,1800,'ART-021');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (4,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(4,2,1,'Saignées et passage des gaines',1,6,4,10000,'ART-006'),
(4,2,2,'Soudure de fibre optique',1,7,1,35000,'ART-068');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (5,'DEVIS','BROUILLON','2026-09-26 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0014',14,35);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (5,45);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (5,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(5,1,1,'Routeur professionnel 4 ports',3,NULL,NULL,185000,'ART-030'),
(5,1,2,'Pare-feu matériel',2,NULL,NULL,350000,'ART-035');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (5,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(5,2,1,'Formation des utilisateurs',1,7,4,45000,'ART-071'),
(5,2,2,'Tirage de câble fibre optique',1,9,1,30000,'ART-067');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (6,'DEVIS','BROUILLON','2026-09-29 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0021',21,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (6,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (6,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(6,1,1,'Câble feeder 1/2 pouce',14,NULL,NULL,3200,'ART-048'),
(6,1,2,'Antenne sectorielle 5 GHz',2,NULL,NULL,120000,'ART-042');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (6,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(6,2,1,'Recette et tests de liaison',1,4,1,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (7,'DEVIS','BROUILLON','2026-10-02 09:00:00',3,0,0,NULL,2,'TVA_19_25','CLI-0003',3,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (7,45);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (7,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(7,1,1,'Baie 19 pouces 12U',3,NULL,NULL,120000,'ART-038'),
(7,1,2,'Boîtier de raccordement optique',26,NULL,NULL,17500,'ART-028'),
(7,1,3,'Mât télescopique 6 m',3,NULL,NULL,150000,'ART-045'),
(7,1,4,'Jarretière optique SC/LC 3 m',17,NULL,NULL,6500,'ART-022');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (7,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(7,2,1,'Installation d’antenne en hauteur',1,4,3,40000,'ART-069'),
(7,2,2,'Formation des utilisateurs',1,5,1,45000,'ART-071');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (7,3,'Section III – Services');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(7,3,1,'Transport et logistique',2,NULL,NULL,25000,'ART-080'),
(7,3,2,'Extension de garantie 12 mois',1,NULL,NULL,60000,'ART-079');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (8,'DEVIS','BROUILLON','2026-10-05 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0010',10,32);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (8,45);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (8,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(8,1,1,'Régulateur solaire 30 A',2,NULL,NULL,45000,'ART-054'),
(8,1,2,'Routeur professionnel 4 ports',2,NULL,NULL,185000,'ART-030'),
(8,1,3,'Baie 19 pouces 12U',2,NULL,NULL,120000,'ART-038'),
(8,1,4,'Mât télescopique 6 m',2,NULL,NULL,150000,'ART-045'),
(8,1,5,'Ruban isolant',30,NULL,NULL,600,'ART-061');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (8,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(8,2,1,'Recette et tests de liaison',1,9,3,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (9,'DEVIS','BROUILLON','2026-10-08 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0017',17,37);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (9,45);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (9,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(9,1,1,'Gaines thermorétractables (lot)',16,NULL,NULL,4000,'ART-063'),
(9,1,2,'Piquet de terre 2 m',12,NULL,NULL,20000,'ART-005'),
(9,1,3,'Antenne parabolique 60 cm',4,NULL,NULL,85000,'ART-044'),
(9,1,4,'Câble coaxial RG6',7,NULL,NULL,450,'ART-020'),
(9,1,5,'Chevilles et vis (boîte)',24,NULL,NULL,3500,'ART-060');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (9,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(9,2,1,'Technicien réseau (jour)',1,1,1,25000,'ART-065'),
(9,2,2,'Recette et tests de liaison',1,1,4,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (10,'DEVIS','BROUILLON','2026-10-11 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0024',24,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (10,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (10,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(10,1,1,'Câble U1000 R2V 3x6 mm²',2,NULL,NULL,2800,'ART-018'),
(10,1,2,'Disjoncteur différentiel 30 mA 25A',25,NULL,NULL,18500,'ART-010'),
(10,1,3,'Antenne sectorielle 5 GHz',3,NULL,NULL,120000,'ART-042');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (10,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(10,2,1,'Soudure de fibre optique',1,1,3,35000,'ART-068'),
(10,2,2,'Technicien réseau (jour)',1,10,4,25000,'ART-065');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (11,'DEVIS','BROUILLON','2026-10-14 09:00:00',0,10000,0,NULL,2,'TVA_19_25','CLI-0006',6,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (11,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (11,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(11,1,1,'Téléphone IP',23,NULL,NULL,65000,'ART-040'),
(11,1,2,'Interrupteur simple allumage',17,NULL,NULL,1200,'ART-011'),
(11,1,3,'Presse-étoupe PG21',10,NULL,NULL,900,'ART-064'),
(11,1,4,'Passerelle VoIP 8 ports',1,NULL,NULL,140000,'ART-041'),
(11,1,5,'Colliers de serrage (sachet de 100)',14,NULL,NULL,2500,'ART-059');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (11,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(11,2,1,'Technicien réseau (jour)',1,10,3,25000,'ART-065');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (12,'DEVIS','BROUILLON','2026-10-17 09:00:00',0,0,1,'Exonération : projet d’intérêt public (fictif)',2,'TVA_0','CLI-0013',13,34);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (12,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (12,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(12,1,1,'Disjoncteur DPN 16A',3,NULL,NULL,4500,'ART-001'),
(12,1,2,'Presse-étoupe PG21',2,NULL,NULL,900,'ART-064'),
(12,1,3,'Disjoncteur DPN 20A',27,NULL,NULL,5000,'ART-009'),
(12,1,4,'Cordon de brassage RJ45 1 m',12,NULL,NULL,1800,'ART-027'),
(12,1,5,'Colliers de serrage (sachet de 100)',21,NULL,NULL,2500,'ART-059');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (12,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(12,2,1,'Saignées et passage des gaines',1,9,4,10000,'ART-006'),
(12,2,2,'Formation des utilisateurs',1,6,3,45000,'ART-071');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (13,'DEVIS','BROUILLON','2026-10-20 09:00:00',5,0,0,NULL,2,'TVA_19_25','CLI-0020',20,39);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (13,45);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (13,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(13,1,1,'Convertisseur de média fibre',19,NULL,NULL,28000,'ART-039'),
(13,1,2,'Antenne sectorielle 5 GHz',3,NULL,NULL,120000,'ART-042'),
(13,1,3,'Régulateur solaire 30 A',7,NULL,NULL,45000,'ART-054'),
(13,1,4,'Coffret électrique 12 modules',14,NULL,NULL,22000,'ART-013'),
(13,1,5,'Prise RJ45 murale Cat6',20,NULL,NULL,3500,'ART-012');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (13,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(13,2,1,'Recette et tests de liaison',1,2,4,20000,'ART-070'),
(13,2,2,'Ingénieur télécom (jour)',1,1,2,60000,'ART-066');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (14,'DEVIS','BROUILLON','2026-10-23 09:00:00',3,0,0,NULL,2,'TVA_19_25','CLI-0002',2,27);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (14,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (14,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(14,1,1,'Barrette de coupure de terre',23,NULL,NULL,8500,'ART-058'),
(14,1,2,'Onduleur 1 kVA',22,NULL,NULL,95000,'ART-051'),
(14,1,3,'Antenne parabolique 60 cm',29,NULL,NULL,85000,'ART-044'),
(14,1,4,'Contacteur 25A',1,NULL,NULL,12000,'ART-015'),
(14,1,5,'Point d’accès Wi-Fi 6 intérieur',5,NULL,NULL,95000,'ART-033');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (14,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(14,2,1,'Formation des utilisateurs',1,3,2,45000,'ART-071');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (15,'DEVIS','BROUILLON','2026-10-26 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0009',9,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (15,45);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (15,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(15,1,1,'Barrette de coupure de terre',12,NULL,NULL,8500,'ART-058'),
(15,1,2,'Disjoncteur DPN 10A',6,NULL,NULL,4000,'ART-008'),
(15,1,3,'Cordon de brassage RJ45 1 m',9,NULL,NULL,1800,'ART-027'),
(15,1,4,'Jarretière optique SC/LC 3 m',15,NULL,NULL,6500,'ART-022'),
(15,1,5,'Parafoudre type 2',16,NULL,NULL,45000,'ART-014');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (15,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(15,2,1,'Tirage de câble fibre optique',1,3,3,30000,'ART-067'),
(15,2,2,'Recette et tests de liaison',1,9,4,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (16,'DEVIS','BROUILLON','2026-10-29 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0016',16,36);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (16,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (16,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(16,1,1,'Câble de terre nu 25 mm²',8,NULL,NULL,1500,'ART-057'),
(16,1,2,'Tableau de répartition 24 modules',1,NULL,NULL,38000,'ART-016');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (16,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(16,2,1,'Recette et tests de liaison',1,6,4,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (17,'DEVIS','BROUILLON','2026-11-01 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0023',23,41);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (17,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (17,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(17,1,1,'Goulotte 40x25 mm (2 m)',6,NULL,NULL,2800,'ART-025'),
(17,1,2,'Câble de terre nu 25 mm²',12,NULL,NULL,1500,'ART-057');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (17,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(17,2,1,'Pose, câblage, mise en service',1,10,3,12500,'ART-007');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (18,'DEVIS','BROUILLON','2026-11-04 09:00:00',2,0,0,NULL,2,'TVA_19_25','CLI-0005',5,29);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (18,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (18,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(18,1,1,'Convertisseur de média fibre',5,NULL,NULL,28000,'ART-039'),
(18,1,2,'Câble coaxial RG6',4,NULL,NULL,450,'ART-020'),
(18,1,3,'Mât télescopique 6 m',2,NULL,NULL,150000,'ART-045'),
(18,1,4,'Baie 19 pouces 12U',1,NULL,NULL,120000,'ART-038');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (18,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(18,2,1,'Technicien réseau (jour)',1,1,3,25000,'ART-065'),
(18,2,2,'Pose, câblage, mise en service',1,3,1,12500,'ART-007');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (19,'DEVIS','BROUILLON','2026-11-07 09:00:00',5,0,0,NULL,2,'TVA_19_25','CLI-0012',12,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (19,60);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (19,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(19,1,1,'Coffret électrique 12 modules',14,NULL,NULL,22000,'ART-013'),
(19,1,2,'Câble UTP Cat6 (305 m)',28,NULL,NULL,85000,'ART-019'),
(19,1,3,'Piquet de terre 2 m',29,NULL,NULL,20000,'ART-005'),
(19,1,4,'Disjoncteur DPN 16A',29,NULL,NULL,4500,'ART-001');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (19,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(19,2,1,'Installation d’antenne en hauteur',1,1,1,40000,'ART-069'),
(19,2,2,'Saignées et passage des gaines',1,4,1,10000,'ART-006');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (20,'DEVIS','BROUILLON','2026-11-10 09:00:00',0,0,1,'Exonération : projet d’intérêt public (fictif)',2,'TVA_0','CLI-0019',19,38);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (20,60);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (20,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(20,1,1,'Onduleur 3 kVA',3,NULL,NULL,280000,'ART-052'),
(20,1,2,'Switch 8 ports non manageable',23,NULL,NULL,35000,'ART-032'),
(20,1,3,'Passerelle VoIP 8 ports',3,NULL,NULL,140000,'ART-041'),
(20,1,4,'Liaison radio point à point 5 GHz (paire)',1,NULL,NULL,380000,'ART-043');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (20,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(20,2,1,'Soudure de fibre optique',1,10,4,35000,'ART-068'),
(20,2,2,'Ingénieur télécom (jour)',1,7,1,60000,'ART-066');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (21,'DEVIS','BROUILLON','2026-11-13 09:00:00',3,0,0,NULL,2,'TVA_19_25','CLI-0001',1,26);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (21,60);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (21,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(21,1,1,'Câble fibre optique monomode 12 fibres',24,NULL,NULL,1800,'ART-021'),
(21,1,2,'Gaines thermorétractables (lot)',23,NULL,NULL,4000,'ART-063'),
(21,1,3,'Panneau solaire 300 W',2,NULL,NULL,105000,'ART-055'),
(21,1,4,'Goulotte 40x25 mm (2 m)',29,NULL,NULL,2800,'ART-025'),
(21,1,5,'Prise de courant 2P+T',1,NULL,NULL,1500,'ART-004');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (21,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(21,2,1,'Soudure de fibre optique',1,2,3,35000,'ART-068'),
(21,2,2,'Tirage de câble fibre optique',1,7,3,30000,'ART-067');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (22,'DEVIS','BROUILLON','2026-11-16 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0008',8,31);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (22,60);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (22,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(22,1,1,'Connecteur N mâle',6,NULL,NULL,4500,'ART-049'),
(22,1,2,'Disjoncteur différentiel 30 mA 25A',20,NULL,NULL,18500,'ART-010');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (22,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(22,2,1,'Pose, câblage, mise en service',1,1,2,12500,'ART-007');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (23,'DEVIS','BROUILLON','2026-11-19 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0015',15,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (23,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (23,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(23,1,1,'Routeur professionnel 4 ports',1,NULL,NULL,185000,'ART-030'),
(23,1,2,'Téléphone IP',12,NULL,NULL,65000,'ART-040');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (23,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(23,2,1,'Installation d’antenne en hauteur',1,4,4,40000,'ART-069'),
(23,2,2,'Formation des utilisateurs',1,4,2,45000,'ART-071');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (23,3,'Section III – Services');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(23,3,1,'Transport et logistique',3,NULL,NULL,25000,'ART-080');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (24,'DEVIS','BROUILLON','2026-11-22 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0022',22,40);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (24,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (24,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(24,1,1,'Câble TH 1,5 mm²',18,NULL,NULL,18000,'ART-017'),
(24,1,2,'Câble TH 2,5 mm²',16,NULL,NULL,25000,'ART-002'),
(24,1,3,'Câble coaxial RG6',14,NULL,NULL,450,'ART-020');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (24,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(24,2,1,'Soudure de fibre optique',1,10,1,35000,'ART-068'),
(24,2,2,'Technicien réseau (jour)',1,3,1,25000,'ART-065');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (25,'DEVIS','BROUILLON','2026-11-25 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0004',4,28);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (25,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (25,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(25,1,1,'Liaison radio point à point 5 GHz (paire)',2,NULL,NULL,380000,'ART-043'),
(25,1,2,'Modem 4G LTE',2,NULL,NULL,45000,'ART-036'),
(25,1,3,'Onduleur 1 kVA',22,NULL,NULL,95000,'ART-051'),
(25,1,4,'Parafoudre coaxial',27,NULL,NULL,22000,'ART-050');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (25,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(25,2,1,'Ingénieur télécom (jour)',1,8,1,60000,'ART-066');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (26,'DEVIS','BROUILLON','2026-11-28 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0011',11,33);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (26,15);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (26,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(26,1,1,'Câble feeder 1/2 pouce',18,NULL,NULL,3200,'ART-048'),
(26,1,2,'Panneau de brassage 24 ports',27,NULL,NULL,32000,'ART-026'),
(26,1,3,'Gaines thermorétractables (lot)',9,NULL,NULL,4000,'ART-063'),
(26,1,4,'Batterie 12 V 100 Ah',2,NULL,NULL,115000,'ART-053'),
(26,1,5,'Câble TH 1,5 mm²',28,NULL,NULL,18000,'ART-017');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (26,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(26,2,1,'Soudure de fibre optique',1,6,4,35000,'ART-068');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (27,'DEVIS','BROUILLON','2026-12-01 09:00:00',5,0,0,NULL,2,'TVA_19_25','CLI-0018',18,NULL);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (27,15);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (27,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(27,1,1,'Contacteur 25A',5,NULL,NULL,12000,'ART-015'),
(27,1,2,'Coffret électrique 12 modules',16,NULL,NULL,22000,'ART-013'),
(27,1,3,'Liaison radio point à point 5 GHz (paire)',1,NULL,NULL,380000,'ART-043'),
(27,1,4,'Chemin de câbles 100 mm (3 m)',12,NULL,NULL,9500,'ART-029');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (27,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(27,2,1,'Saignées et passage des gaines',1,2,3,10000,'ART-006'),
(27,2,2,'Technicien réseau (jour)',1,6,3,25000,'ART-065');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (27,3,'Section III – Services');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(27,3,1,'Audit de site radio',3,NULL,NULL,150000,'ART-072');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (28,'DEVIS','BROUILLON','2026-12-04 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0025',25,42);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (28,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (28,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(28,1,1,'Presse-étoupe PG21',13,NULL,NULL,900,'ART-064'),
(28,1,2,'Boîtier de raccordement optique',18,NULL,NULL,17500,'ART-028');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (28,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(28,2,1,'Formation des utilisateurs',1,2,1,45000,'ART-071');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (28,3,'Section III – Services');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(28,3,1,'Configuration de routeur',2,NULL,NULL,50000,'ART-077'),
(28,3,2,'Hébergement de baie en salle technique',1,NULL,NULL,90000,'ART-076');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (29,'DEVIS','BROUILLON','2026-12-07 09:00:00',0,0,0,NULL,2,'TVA_19_25','CLI-0007',7,30);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (29,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (29,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(29,1,1,'Chevilles et vis (boîte)',10,NULL,NULL,3500,'ART-060'),
(29,1,2,'Câble fibre optique monomode 12 fibres',12,NULL,NULL,1800,'ART-021'),
(29,1,3,'Serveur rack 1U',1,NULL,NULL,650000,'ART-037');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (29,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(29,2,1,'Ingénieur télécom (jour)',1,10,4,60000,'ART-066'),
(29,2,2,'Saignées et passage des gaines',1,7,3,10000,'ART-006');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (30,'DEVIS','BROUILLON','2026-12-10 09:00:00',3,0,0,NULL,2,'TVA_19_25','CLI-0014',14,35);
INSERT INTO DEVIS (id_document, duree_validite_jours) VALUES (30,30);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (30,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(30,1,1,'Parafoudre type 2',18,NULL,NULL,45000,'ART-014'),
(30,1,2,'Connecteurs RJ45 Cat6 (lot de 100)',5,NULL,NULL,15000,'ART-023');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (30,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(30,2,1,'Saignées et passage des gaines',1,2,1,10000,'ART-006');

-- ---------- FACTURES (31 à 48), converties depuis les devis 1 à 18 ----------
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (31,'FACTURE','BROUILLON','2026-09-24 09:00:00',2,0,0,NULL,3,'TVA_19_25','CLI-0007',7,30);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (31,'2026-10-24',1);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (31,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(31,1,1,'Disjoncteur DPN 16A',13,NULL,NULL,4500,'ART-001'),
(31,1,2,'Câble TH 2,5 mm²',9,NULL,NULL,25000,'ART-002'),
(31,1,3,'Interrupteur va-et-vient',23,NULL,NULL,1500,'ART-003'),
(31,1,4,'Prise de courant 2P+T',28,NULL,NULL,1500,'ART-004'),
(31,1,5,'Piquet de terre 2 m',4,NULL,NULL,20000,'ART-005');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (31,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(31,2,1,'Saignées et passage des gaines',1,5,3,10000,'ART-006'),
(31,2,2,'Pose, câblage, mise en service',1,7,2,12500,'ART-007');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (32,'FACTURE','BROUILLON','2026-09-27 09:00:00',2,0,0,NULL,3,'TVA_19_25','CLI-0018',18,NULL);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (32,'2026-10-27',2);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (32,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(32,1,1,'Colliers de serrage (sachet de 100)',29,NULL,NULL,2500,'ART-059'),
(32,1,2,'Câble TH 1,5 mm²',20,NULL,NULL,18000,'ART-017');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (32,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(32,2,1,'Formation des utilisateurs',1,10,4,45000,'ART-071'),
(32,2,2,'Recette et tests de liaison',1,4,1,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (33,'FACTURE','BROUILLON','2026-09-30 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0025',25,42);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (33,'2026-10-30',3);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (33,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(33,1,1,'Panneau solaire 300 W',3,NULL,NULL,105000,'ART-055'),
(33,1,2,'Chevilles et vis (boîte)',16,NULL,NULL,3500,'ART-060');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (33,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(33,2,1,'Ingénieur télécom (jour)',1,5,3,60000,'ART-066'),
(33,2,2,'Installation d’antenne en hauteur',1,6,4,40000,'ART-069');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (34,'FACTURE','BROUILLON','2026-10-03 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0007',7,30);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (34,'2026-11-02',4);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (34,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(34,1,1,'Disjoncteur DPN 10A',10,NULL,NULL,4000,'ART-008'),
(34,1,2,'Baie 19 pouces 12U',2,NULL,NULL,120000,'ART-038'),
(34,1,3,'Serveur rack 1U',1,NULL,NULL,650000,'ART-037'),
(34,1,4,'Câble fibre optique monomode 12 fibres',29,NULL,NULL,1800,'ART-021');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (34,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(34,2,1,'Saignées et passage des gaines',1,6,4,10000,'ART-006'),
(34,2,2,'Soudure de fibre optique',1,7,1,35000,'ART-068');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (35,'FACTURE','BROUILLON','2026-10-06 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0014',14,35);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (35,'2026-11-05',5);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (35,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(35,1,1,'Routeur professionnel 4 ports',3,NULL,NULL,185000,'ART-030'),
(35,1,2,'Pare-feu matériel',2,NULL,NULL,350000,'ART-035');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (35,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(35,2,1,'Formation des utilisateurs',1,7,4,45000,'ART-071'),
(35,2,2,'Tirage de câble fibre optique',1,9,1,30000,'ART-067');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (36,'FACTURE','BROUILLON','2026-10-09 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0021',21,NULL);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (36,'2026-11-08',6);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (36,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(36,1,1,'Câble feeder 1/2 pouce',14,NULL,NULL,3200,'ART-048'),
(36,1,2,'Antenne sectorielle 5 GHz',2,NULL,NULL,120000,'ART-042');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (36,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(36,2,1,'Recette et tests de liaison',1,4,1,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (37,'FACTURE','BROUILLON','2026-10-12 09:00:00',3,0,0,NULL,3,'TVA_19_25','CLI-0003',3,NULL);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (37,'2026-11-11',7);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (37,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(37,1,1,'Baie 19 pouces 12U',3,NULL,NULL,120000,'ART-038'),
(37,1,2,'Boîtier de raccordement optique',26,NULL,NULL,17500,'ART-028'),
(37,1,3,'Mât télescopique 6 m',3,NULL,NULL,150000,'ART-045'),
(37,1,4,'Jarretière optique SC/LC 3 m',17,NULL,NULL,6500,'ART-022');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (37,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(37,2,1,'Installation d’antenne en hauteur',1,4,3,40000,'ART-069'),
(37,2,2,'Formation des utilisateurs',1,5,1,45000,'ART-071');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (37,3,'Section III – Services');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(37,3,1,'Transport et logistique',2,NULL,NULL,25000,'ART-080'),
(37,3,2,'Extension de garantie 12 mois',1,NULL,NULL,60000,'ART-079');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (38,'FACTURE','BROUILLON','2026-10-15 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0010',10,32);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (38,'2026-11-14',8);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (38,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(38,1,1,'Régulateur solaire 30 A',2,NULL,NULL,45000,'ART-054'),
(38,1,2,'Routeur professionnel 4 ports',2,NULL,NULL,185000,'ART-030'),
(38,1,3,'Baie 19 pouces 12U',2,NULL,NULL,120000,'ART-038'),
(38,1,4,'Mât télescopique 6 m',2,NULL,NULL,150000,'ART-045'),
(38,1,5,'Ruban isolant',30,NULL,NULL,600,'ART-061');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (38,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(38,2,1,'Recette et tests de liaison',1,9,3,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (39,'FACTURE','BROUILLON','2026-10-18 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0017',17,37);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (39,'2026-11-17',9);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (39,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(39,1,1,'Gaines thermorétractables (lot)',16,NULL,NULL,4000,'ART-063'),
(39,1,2,'Piquet de terre 2 m',12,NULL,NULL,20000,'ART-005'),
(39,1,3,'Antenne parabolique 60 cm',4,NULL,NULL,85000,'ART-044'),
(39,1,4,'Câble coaxial RG6',7,NULL,NULL,450,'ART-020'),
(39,1,5,'Chevilles et vis (boîte)',24,NULL,NULL,3500,'ART-060');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (39,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(39,2,1,'Technicien réseau (jour)',1,1,1,25000,'ART-065'),
(39,2,2,'Recette et tests de liaison',1,1,4,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (40,'FACTURE','BROUILLON','2026-10-21 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0024',24,NULL);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (40,'2026-11-20',10);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (40,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(40,1,1,'Câble U1000 R2V 3x6 mm²',2,NULL,NULL,2800,'ART-018'),
(40,1,2,'Disjoncteur différentiel 30 mA 25A',25,NULL,NULL,18500,'ART-010'),
(40,1,3,'Antenne sectorielle 5 GHz',3,NULL,NULL,120000,'ART-042');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (40,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(40,2,1,'Soudure de fibre optique',1,1,3,35000,'ART-068'),
(40,2,2,'Technicien réseau (jour)',1,10,4,25000,'ART-065');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (41,'FACTURE','BROUILLON','2026-10-24 09:00:00',0,10000,0,NULL,3,'TVA_19_25','CLI-0006',6,NULL);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (41,'2026-11-23',11);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (41,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(41,1,1,'Téléphone IP',23,NULL,NULL,65000,'ART-040'),
(41,1,2,'Interrupteur simple allumage',17,NULL,NULL,1200,'ART-011'),
(41,1,3,'Presse-étoupe PG21',10,NULL,NULL,900,'ART-064'),
(41,1,4,'Passerelle VoIP 8 ports',1,NULL,NULL,140000,'ART-041'),
(41,1,5,'Colliers de serrage (sachet de 100)',14,NULL,NULL,2500,'ART-059');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (41,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(41,2,1,'Technicien réseau (jour)',1,10,3,25000,'ART-065');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (42,'FACTURE','BROUILLON','2026-10-27 09:00:00',0,0,1,'Exonération : projet d’intérêt public (fictif)',3,'TVA_0','CLI-0013',13,34);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (42,'2026-11-26',12);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (42,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(42,1,1,'Disjoncteur DPN 16A',3,NULL,NULL,4500,'ART-001'),
(42,1,2,'Presse-étoupe PG21',2,NULL,NULL,900,'ART-064'),
(42,1,3,'Disjoncteur DPN 20A',27,NULL,NULL,5000,'ART-009'),
(42,1,4,'Cordon de brassage RJ45 1 m',12,NULL,NULL,1800,'ART-027'),
(42,1,5,'Colliers de serrage (sachet de 100)',21,NULL,NULL,2500,'ART-059');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (42,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(42,2,1,'Saignées et passage des gaines',1,9,4,10000,'ART-006'),
(42,2,2,'Formation des utilisateurs',1,6,3,45000,'ART-071');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (43,'FACTURE','BROUILLON','2026-10-30 09:00:00',5,0,0,NULL,3,'TVA_19_25','CLI-0020',20,39);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (43,'2026-11-29',13);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (43,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(43,1,1,'Convertisseur de média fibre',19,NULL,NULL,28000,'ART-039'),
(43,1,2,'Antenne sectorielle 5 GHz',3,NULL,NULL,120000,'ART-042'),
(43,1,3,'Régulateur solaire 30 A',7,NULL,NULL,45000,'ART-054'),
(43,1,4,'Coffret électrique 12 modules',14,NULL,NULL,22000,'ART-013'),
(43,1,5,'Prise RJ45 murale Cat6',20,NULL,NULL,3500,'ART-012');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (43,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(43,2,1,'Recette et tests de liaison',1,2,4,20000,'ART-070'),
(43,2,2,'Ingénieur télécom (jour)',1,1,2,60000,'ART-066');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (44,'FACTURE','BROUILLON','2026-11-02 09:00:00',3,0,0,NULL,3,'TVA_19_25','CLI-0002',2,27);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (44,'2026-12-02',14);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (44,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(44,1,1,'Barrette de coupure de terre',23,NULL,NULL,8500,'ART-058'),
(44,1,2,'Onduleur 1 kVA',22,NULL,NULL,95000,'ART-051'),
(44,1,3,'Antenne parabolique 60 cm',29,NULL,NULL,85000,'ART-044'),
(44,1,4,'Contacteur 25A',1,NULL,NULL,12000,'ART-015'),
(44,1,5,'Point d’accès Wi-Fi 6 intérieur',5,NULL,NULL,95000,'ART-033');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (44,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(44,2,1,'Formation des utilisateurs',1,3,2,45000,'ART-071');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (45,'FACTURE','BROUILLON','2026-11-05 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0009',9,NULL);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (45,'2026-12-05',15);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (45,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(45,1,1,'Barrette de coupure de terre',12,NULL,NULL,8500,'ART-058'),
(45,1,2,'Disjoncteur DPN 10A',6,NULL,NULL,4000,'ART-008'),
(45,1,3,'Cordon de brassage RJ45 1 m',9,NULL,NULL,1800,'ART-027'),
(45,1,4,'Jarretière optique SC/LC 3 m',15,NULL,NULL,6500,'ART-022'),
(45,1,5,'Parafoudre type 2',16,NULL,NULL,45000,'ART-014');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (45,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(45,2,1,'Tirage de câble fibre optique',1,3,3,30000,'ART-067'),
(45,2,2,'Recette et tests de liaison',1,9,4,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (46,'FACTURE','BROUILLON','2026-11-08 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0016',16,36);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (46,'2026-12-08',16);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (46,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(46,1,1,'Câble de terre nu 25 mm²',8,NULL,NULL,1500,'ART-057'),
(46,1,2,'Tableau de répartition 24 modules',1,NULL,NULL,38000,'ART-016');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (46,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(46,2,1,'Recette et tests de liaison',1,6,4,20000,'ART-070');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (47,'FACTURE','BROUILLON','2026-11-11 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0023',23,41);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (47,'2026-12-11',17);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (47,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(47,1,1,'Goulotte 40x25 mm (2 m)',6,NULL,NULL,2800,'ART-025'),
(47,1,2,'Câble de terre nu 25 mm²',12,NULL,NULL,1500,'ART-057');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (47,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(47,2,1,'Pose, câblage, mise en service',1,10,3,12500,'ART-007');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (48,'FACTURE','BROUILLON','2026-11-14 09:00:00',2,0,0,NULL,3,'TVA_19_25','CLI-0005',5,29);
INSERT INTO FACTURE (id_document, date_echeance, id_document_devis) VALUES (48,'2026-12-14',18);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (48,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(48,1,1,'Convertisseur de média fibre',5,NULL,NULL,28000,'ART-039'),
(48,1,2,'Câble coaxial RG6',4,NULL,NULL,450,'ART-020'),
(48,1,3,'Mât télescopique 6 m',2,NULL,NULL,150000,'ART-045'),
(48,1,4,'Baie 19 pouces 12U',1,NULL,NULL,120000,'ART-038');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (48,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(48,2,1,'Technicien réseau (jour)',1,1,3,25000,'ART-065'),
(48,2,2,'Pose, câblage, mise en service',1,3,1,12500,'ART-007');

-- ---------- AVOIRS (49 et 50) : avoirs totaux des factures des devis 3 et 8 ----------
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (49,'AVOIR','BROUILLON','2026-10-20 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0025',25,42);
INSERT INTO AVOIR (id_document, motif_avoir, id_document_facture) VALUES (49,'Annulation de la facture : erreur de commande du client (fictif)',33);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (49,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(49,1,1,'Panneau solaire 300 W',3,NULL,NULL,105000,'ART-055'),
(49,1,2,'Chevilles et vis (boîte)',16,NULL,NULL,3500,'ART-060');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (49,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(49,2,1,'Ingénieur télécom (jour)',1,5,3,60000,'ART-066'),
(49,2,2,'Installation d’antenne en hauteur',1,6,4,40000,'ART-069');
INSERT INTO DOCUMENT (id_document, type_document, statut, date_creation, taux_remise, montant_remise, exonere, motif_exoneration, id_utilisateur, code_taux, code_client, id_adresse_facturation, id_adresse_execution) VALUES (50,'AVOIR','BROUILLON','2026-11-04 09:00:00',0,0,0,NULL,3,'TVA_19_25','CLI-0010',10,32);
INSERT INTO AVOIR (id_document, motif_avoir, id_document_facture) VALUES (50,'Annulation de la facture : prestation non réalisée (fictif)',38);
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (50,1,'Section I – Fournitures');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(50,1,1,'Régulateur solaire 30 A',2,NULL,NULL,45000,'ART-054'),
(50,1,2,'Routeur professionnel 4 ports',2,NULL,NULL,185000,'ART-030'),
(50,1,3,'Baie 19 pouces 12U',2,NULL,NULL,120000,'ART-038'),
(50,1,4,'Mât télescopique 6 m',2,NULL,NULL,150000,'ART-045'),
(50,1,5,'Ruban isolant',30,NULL,NULL,600,'ART-061');
INSERT INTO SECTION (id_document, num_section, titre_section) VALUES (50,2,'Section II – Main-d’œuvre');
INSERT INTO LIGNE (id_document, num_section, num_ligne, libelle_ligne, quantite, nb_jours, nb_personnes, pu_applique_ht, ref_article) VALUES
(50,2,1,'Recette et tests de liaison',1,9,3,20000,'ART-070');

-- ---------- ÉMISSIONS (cycle de vie : BROUILLON -> émis -> état final) ----------
UPDATE DOCUMENT SET numero='DEV-2026-0001', date_emission='2026-09-14', statut='ENVOYE' WHERE id_document=1;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=1;
UPDATE DOCUMENT SET numero='DEV-2026-0002', date_emission='2026-09-17', statut='ENVOYE' WHERE id_document=2;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=2;
UPDATE DOCUMENT SET numero='DEV-2026-0003', date_emission='2026-09-20', statut='ENVOYE' WHERE id_document=3;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=3;
UPDATE DOCUMENT SET numero='DEV-2026-0004', date_emission='2026-09-23', statut='ENVOYE' WHERE id_document=4;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=4;
UPDATE DOCUMENT SET numero='DEV-2026-0005', date_emission='2026-09-26', statut='ENVOYE' WHERE id_document=5;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=5;
UPDATE DOCUMENT SET numero='DEV-2026-0006', date_emission='2026-09-29', statut='ENVOYE' WHERE id_document=6;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=6;
UPDATE DOCUMENT SET numero='DEV-2026-0007', date_emission='2026-10-02', statut='ENVOYE' WHERE id_document=7;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=7;
UPDATE DOCUMENT SET numero='DEV-2026-0008', date_emission='2026-10-05', statut='ENVOYE' WHERE id_document=8;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=8;
UPDATE DOCUMENT SET numero='DEV-2026-0009', date_emission='2026-10-08', statut='ENVOYE' WHERE id_document=9;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=9;
UPDATE DOCUMENT SET numero='DEV-2026-0010', date_emission='2026-10-11', statut='ENVOYE' WHERE id_document=10;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=10;
UPDATE DOCUMENT SET numero='DEV-2026-0011', date_emission='2026-10-14', statut='ENVOYE' WHERE id_document=11;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=11;
UPDATE DOCUMENT SET numero='DEV-2026-0012', date_emission='2026-10-17', statut='ENVOYE' WHERE id_document=12;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=12;
UPDATE DOCUMENT SET numero='DEV-2026-0013', date_emission='2026-10-20', statut='ENVOYE' WHERE id_document=13;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=13;
UPDATE DOCUMENT SET numero='DEV-2026-0014', date_emission='2026-10-23', statut='ENVOYE' WHERE id_document=14;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=14;
UPDATE DOCUMENT SET numero='DEV-2026-0015', date_emission='2026-10-26', statut='ENVOYE' WHERE id_document=15;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=15;
UPDATE DOCUMENT SET numero='DEV-2026-0016', date_emission='2026-10-29', statut='ENVOYE' WHERE id_document=16;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=16;
UPDATE DOCUMENT SET numero='DEV-2026-0017', date_emission='2026-11-01', statut='ENVOYE' WHERE id_document=17;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=17;
UPDATE DOCUMENT SET numero='DEV-2026-0018', date_emission='2026-11-04', statut='ENVOYE' WHERE id_document=18;
UPDATE DOCUMENT SET statut='ACCEPTE' WHERE id_document=18;
UPDATE DOCUMENT SET numero='DEV-2026-0019', date_emission='2026-11-07', statut='ENVOYE' WHERE id_document=19;
UPDATE DOCUMENT SET numero='DEV-2026-0020', date_emission='2026-11-10', statut='ENVOYE' WHERE id_document=20;
UPDATE DOCUMENT SET numero='DEV-2026-0021', date_emission='2026-11-13', statut='ENVOYE' WHERE id_document=21;
UPDATE DOCUMENT SET numero='DEV-2026-0022', date_emission='2026-11-16', statut='ENVOYE' WHERE id_document=22;
UPDATE DOCUMENT SET numero='DEV-2026-0023', date_emission='2026-11-19', statut='ENVOYE' WHERE id_document=23;
UPDATE DOCUMENT SET statut='REFUSE' WHERE id_document=23;
UPDATE DOCUMENT SET numero='DEV-2026-0024', date_emission='2026-11-22', statut='ENVOYE' WHERE id_document=24;
UPDATE DOCUMENT SET statut='REFUSE' WHERE id_document=24;
UPDATE DOCUMENT SET numero='DEV-2026-0025', date_emission='2026-11-25', statut='ENVOYE' WHERE id_document=25;
UPDATE DOCUMENT SET statut='REFUSE' WHERE id_document=25;
UPDATE DOCUMENT SET numero='DEV-2026-0026', date_emission='2026-11-28', statut='ENVOYE' WHERE id_document=26;
UPDATE DOCUMENT SET statut='EXPIRE' WHERE id_document=26;
UPDATE DOCUMENT SET numero='DEV-2026-0027', date_emission='2026-12-01', statut='ENVOYE' WHERE id_document=27;
UPDATE DOCUMENT SET statut='EXPIRE' WHERE id_document=27;
UPDATE DOCUMENT SET numero='FAC-2026-0001', date_emission='2026-09-24', statut='EMISE' WHERE id_document=31;
UPDATE DOCUMENT SET numero='FAC-2026-0002', date_emission='2026-09-27', statut='EMISE' WHERE id_document=32;
UPDATE DOCUMENT SET numero='FAC-2026-0003', date_emission='2026-09-30', statut='EMISE' WHERE id_document=33;
UPDATE DOCUMENT SET numero='FAC-2026-0004', date_emission='2026-10-03', statut='EMISE' WHERE id_document=34;
UPDATE DOCUMENT SET numero='FAC-2026-0005', date_emission='2026-10-06', statut='EMISE' WHERE id_document=35;
UPDATE DOCUMENT SET numero='FAC-2026-0006', date_emission='2026-10-09', statut='EMISE' WHERE id_document=36;
UPDATE DOCUMENT SET numero='FAC-2026-0007', date_emission='2026-10-12', statut='EMISE' WHERE id_document=37;
UPDATE DOCUMENT SET numero='FAC-2026-0008', date_emission='2026-10-15', statut='EMISE' WHERE id_document=38;
UPDATE DOCUMENT SET numero='FAC-2026-0009', date_emission='2026-10-18', statut='EMISE' WHERE id_document=39;
UPDATE DOCUMENT SET numero='FAC-2026-0010', date_emission='2026-10-21', statut='EMISE' WHERE id_document=40;
UPDATE DOCUMENT SET numero='FAC-2026-0011', date_emission='2026-10-24', statut='EMISE' WHERE id_document=41;
UPDATE DOCUMENT SET numero='FAC-2026-0012', date_emission='2026-10-27', statut='EMISE' WHERE id_document=42;
UPDATE DOCUMENT SET numero='FAC-2026-0013', date_emission='2026-10-30', statut='EMISE' WHERE id_document=43;
UPDATE DOCUMENT SET numero='FAC-2026-0014', date_emission='2026-11-02', statut='EMISE' WHERE id_document=44;
UPDATE DOCUMENT SET numero='FAC-2026-0015', date_emission='2026-11-05', statut='EMISE' WHERE id_document=45;
UPDATE DOCUMENT SET numero='FAC-2026-0016', date_emission='2026-11-08', statut='EMISE' WHERE id_document=46;
UPDATE DOCUMENT SET numero='FAC-2026-0017', date_emission='2026-11-11', statut='EMISE' WHERE id_document=47;
UPDATE DOCUMENT SET numero='FAC-2026-0018', date_emission='2026-11-14', statut='EMISE' WHERE id_document=48;
UPDATE DOCUMENT SET numero='AV-2026-0001', date_emission='2026-10-20', statut='EMIS' WHERE id_document=49;
UPDATE DOCUMENT SET statut='ANNULEE_AVOIR' WHERE id_document=33;
UPDATE DOCUMENT SET numero='AV-2026-0002', date_emission='2026-11-04', statut='EMIS' WHERE id_document=50;
UPDATE DOCUMENT SET statut='ANNULEE_AVOIR' WHERE id_document=38;

-- ---------- RÈGLEMENTS (le déclencheur met à jour PART_PAYEE / PAYEE) ----------
INSERT INTO REGLEMENT (num_reglement, date_reglement, montant, mode_paiement, reference_paiement, id_document_facture) VALUES
('REG-2026-0001','2026-09-29',447009,'MOBILE_MONEY','REF-031-001',31),
('REG-2026-0002','2026-10-02',1351252,'CHEQUE','REF-032-002',32),
('REG-2026-0003','2026-10-08',874818,'ESPECES','REF-034-003',34),
('REG-2026-0004','2026-10-11',1660557,'VIREMENT','REF-035-004',35),
('REG-2026-0005','2026-10-14',217512,'MOBILE_MONEY','REF-036-005',36),
('REG-2026-0006','2026-10-17',1266903,'VIREMENT','REF-037-006',37),
('REG-2026-0007','2026-10-22',447008,'MOBILE_MONEY','REF-031-007',31),
('REG-2026-0008','2026-10-23',498555,'CHEQUE','REF-039-008',39),
('REG-2026-0009','2026-10-25',1351251,'ESPECES','REF-032-009',32),
('REG-2026-0010','2026-10-31',874818,'VIREMENT','REF-034-010',34),
('REG-2026-0011','2026-11-02',2305222,'MOBILE_MONEY','REF-040-011',40),
('REG-2026-0012','2026-11-03',1660556,'VIREMENT','REF-035-012',35),
('REG-2026-0013','2026-11-03',845125,'MOBILE_MONEY','REF-043-013',43),
('REG-2026-0014','2026-11-05',2908985,'CHEQUE','REF-041-014',41),
('REG-2026-0015','2026-11-06',217512,'ESPECES','REF-036-015',36),
('REG-2026-0016','2026-11-06',2548265,'VIREMENT','REF-044-016',44),
('REG-2026-0017','2026-11-08',1394400,'MOBILE_MONEY','REF-042-017',42),
('REG-2026-0018','2026-11-09',1266903,'VIREMENT','REF-037-018',37),
('REG-2026-0019','2026-11-09',930007,'MOBILE_MONEY','REF-045-019',45),
('REG-2026-0020','2026-11-12',252810,'CHEQUE','REF-046-020',46),
('REG-2026-0021','2026-11-15',498554,'ESPECES','REF-039-021',39),
('REG-2026-0022','2026-11-19',422562,'VIREMENT','REF-043-022',43),
('REG-2026-0023','2026-11-22',1274133,'MOBILE_MONEY','REF-044-023',44),
('REG-2026-0024','2026-11-25',465003,'VIREMENT','REF-045-024',45),
('REG-2026-0025','2026-11-28',126405,'MOBILE_MONEY','REF-046-025',46);

-- ---------- COMPTEUR aligné sur les numéros posés ----------
INSERT INTO COMPTEUR (type_document, annee, derniere_valeur) VALUES ('DEVIS',2026,27),('FACTURE',2026,18),('AVOIR',2026,2);

-- ---------- JOURNAL D'AUDIT ----------
INSERT INTO JOURNAL (horodatage, action, table_cible, id_cible, detail, id_utilisateur) VALUES
('2026-09-14 08:00:00','CONNEXION','UTILISATEUR','1','Connexion réussie',1),
('2026-09-14 08:30:00','CONNEXION','UTILISATEUR','2','Connexion réussie',2),
('2026-09-14 09:30:00','EMISSION','DOCUMENT','DEV-2026-0001','Émission du devis DEV-2026-0001',2),
('2026-09-17 09:30:00','EMISSION','DOCUMENT','DEV-2026-0002','Émission du devis DEV-2026-0002',2),
('2026-09-20 09:30:00','EMISSION','DOCUMENT','DEV-2026-0003','Émission du devis DEV-2026-0003',2),
('2026-09-23 09:30:00','EMISSION','DOCUMENT','DEV-2026-0004','Émission du devis DEV-2026-0004',2),
('2026-09-24 09:00:00','CONNEXION','UTILISATEUR','3','Connexion réussie',3),
('2026-09-24 09:10:00','CONVERSION','DOCUMENT','31','Devis DEV-2026-0001 converti en facture brouillon',3),
('2026-09-24 09:40:00','EMISSION','DOCUMENT','FAC-2026-0001','Émission de la facture FAC-2026-0001',3),
('2026-09-26 09:30:00','EMISSION','DOCUMENT','DEV-2026-0005','Émission du devis DEV-2026-0005',2),
('2026-09-27 09:10:00','CONVERSION','DOCUMENT','32','Devis DEV-2026-0002 converti en facture brouillon',3),
('2026-09-27 09:40:00','EMISSION','DOCUMENT','FAC-2026-0002','Émission de la facture FAC-2026-0002',3),
('2026-09-29 09:30:00','EMISSION','DOCUMENT','DEV-2026-0006','Émission du devis DEV-2026-0006',2),
('2026-09-29 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0001','Règlement de 447009 FCFA (MOBILE_MONEY)',3),
('2026-09-30 09:10:00','CONVERSION','DOCUMENT','33','Devis DEV-2026-0003 converti en facture brouillon',3),
('2026-09-30 09:40:00','EMISSION','DOCUMENT','FAC-2026-0003','Émission de la facture FAC-2026-0003',3),
('2026-10-02 09:30:00','EMISSION','DOCUMENT','DEV-2026-0007','Émission du devis DEV-2026-0007',2),
('2026-10-02 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0002','Règlement de 1351252 FCFA (CHEQUE)',3),
('2026-10-03 09:10:00','CONVERSION','DOCUMENT','34','Devis DEV-2026-0004 converti en facture brouillon',3),
('2026-10-03 09:40:00','EMISSION','DOCUMENT','FAC-2026-0004','Émission de la facture FAC-2026-0004',3),
('2026-10-05 09:30:00','EMISSION','DOCUMENT','DEV-2026-0008','Émission du devis DEV-2026-0008',2),
('2026-10-06 09:10:00','CONVERSION','DOCUMENT','35','Devis DEV-2026-0005 converti en facture brouillon',3),
('2026-10-06 09:40:00','EMISSION','DOCUMENT','FAC-2026-0005','Émission de la facture FAC-2026-0005',3),
('2026-10-08 09:30:00','EMISSION','DOCUMENT','DEV-2026-0009','Émission du devis DEV-2026-0009',2),
('2026-10-08 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0003','Règlement de 874818 FCFA (ESPECES)',3),
('2026-10-09 09:10:00','CONVERSION','DOCUMENT','36','Devis DEV-2026-0006 converti en facture brouillon',3),
('2026-10-09 09:40:00','EMISSION','DOCUMENT','FAC-2026-0006','Émission de la facture FAC-2026-0006',3),
('2026-10-11 09:30:00','EMISSION','DOCUMENT','DEV-2026-0010','Émission du devis DEV-2026-0010',2),
('2026-10-11 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0004','Règlement de 1660557 FCFA (VIREMENT)',3),
('2026-10-12 08:10:00','CONNEXION','UTILISATEUR','2','Connexion réussie',2),
('2026-10-12 09:10:00','CONVERSION','DOCUMENT','37','Devis DEV-2026-0007 converti en facture brouillon',3),
('2026-10-12 09:40:00','EMISSION','DOCUMENT','FAC-2026-0007','Émission de la facture FAC-2026-0007',3),
('2026-10-14 09:30:00','EMISSION','DOCUMENT','DEV-2026-0011','Émission du devis DEV-2026-0011',2),
('2026-10-14 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0005','Règlement de 217512 FCFA (MOBILE_MONEY)',3),
('2026-10-15 09:10:00','CONVERSION','DOCUMENT','38','Devis DEV-2026-0008 converti en facture brouillon',3),
('2026-10-15 09:40:00','EMISSION','DOCUMENT','FAC-2026-0008','Émission de la facture FAC-2026-0008',3),
('2026-10-17 09:30:00','EMISSION','DOCUMENT','DEV-2026-0012','Émission du devis DEV-2026-0012',2),
('2026-10-17 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0006','Règlement de 1266903 FCFA (VIREMENT)',3),
('2026-10-18 09:10:00','CONVERSION','DOCUMENT','39','Devis DEV-2026-0009 converti en facture brouillon',3),
('2026-10-18 09:40:00','EMISSION','DOCUMENT','FAC-2026-0009','Émission de la facture FAC-2026-0009',3),
('2026-10-20 09:30:00','EMISSION','DOCUMENT','DEV-2026-0013','Émission du devis DEV-2026-0013',2),
('2026-10-20 11:00:00','EMISSION','DOCUMENT','AV-2026-0001','Émission de l''avoir AV-2026-0001',3),
('2026-10-21 09:10:00','CONVERSION','DOCUMENT','40','Devis DEV-2026-0010 converti en facture brouillon',3),
('2026-10-21 09:40:00','EMISSION','DOCUMENT','FAC-2026-0010','Émission de la facture FAC-2026-0010',3),
('2026-10-22 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0007','Règlement de 447008 FCFA (MOBILE_MONEY)',3),
('2026-10-23 09:30:00','EMISSION','DOCUMENT','DEV-2026-0014','Émission du devis DEV-2026-0014',2),
('2026-10-23 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0008','Règlement de 498555 FCFA (CHEQUE)',3),
('2026-10-24 09:10:00','CONVERSION','DOCUMENT','41','Devis DEV-2026-0011 converti en facture brouillon',3),
('2026-10-24 09:40:00','EMISSION','DOCUMENT','FAC-2026-0011','Émission de la facture FAC-2026-0011',3),
('2026-10-25 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0009','Règlement de 1351251 FCFA (ESPECES)',3),
('2026-10-26 09:30:00','EMISSION','DOCUMENT','DEV-2026-0015','Émission du devis DEV-2026-0015',2),
('2026-10-26 14:05:00','CONNEXION','UTILISATEUR','3','Connexion réussie',3),
('2026-10-27 09:10:00','CONVERSION','DOCUMENT','42','Devis DEV-2026-0012 converti en facture brouillon',3),
('2026-10-27 09:40:00','EMISSION','DOCUMENT','FAC-2026-0012','Émission de la facture FAC-2026-0012',3),
('2026-10-29 09:30:00','EMISSION','DOCUMENT','DEV-2026-0016','Émission du devis DEV-2026-0016',2),
('2026-10-30 09:10:00','CONVERSION','DOCUMENT','43','Devis DEV-2026-0013 converti en facture brouillon',3),
('2026-10-30 09:40:00','EMISSION','DOCUMENT','FAC-2026-0013','Émission de la facture FAC-2026-0013',3),
('2026-10-31 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0010','Règlement de 874818 FCFA (VIREMENT)',3),
('2026-11-01 09:30:00','EMISSION','DOCUMENT','DEV-2026-0017','Émission du devis DEV-2026-0017',2),
('2026-11-02 09:10:00','CONVERSION','DOCUMENT','44','Devis DEV-2026-0014 converti en facture brouillon',3),
('2026-11-02 09:40:00','EMISSION','DOCUMENT','FAC-2026-0014','Émission de la facture FAC-2026-0014',3),
('2026-11-02 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0011','Règlement de 2305222 FCFA (MOBILE_MONEY)',3),
('2026-11-03 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0012','Règlement de 1660556 FCFA (VIREMENT)',3),
('2026-11-03 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0013','Règlement de 845125 FCFA (MOBILE_MONEY)',3),
('2026-11-04 09:30:00','EMISSION','DOCUMENT','DEV-2026-0018','Émission du devis DEV-2026-0018',2),
('2026-11-04 11:00:00','EMISSION','DOCUMENT','AV-2026-0002','Émission de l''avoir AV-2026-0002',3),
('2026-11-05 09:10:00','CONVERSION','DOCUMENT','45','Devis DEV-2026-0015 converti en facture brouillon',3),
('2026-11-05 09:40:00','EMISSION','DOCUMENT','FAC-2026-0015','Émission de la facture FAC-2026-0015',3),
('2026-11-05 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0014','Règlement de 2908985 FCFA (CHEQUE)',3),
('2026-11-06 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0015','Règlement de 217512 FCFA (ESPECES)',3),
('2026-11-06 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0016','Règlement de 2548265 FCFA (VIREMENT)',3),
('2026-11-07 09:30:00','EMISSION','DOCUMENT','DEV-2026-0019','Émission du devis DEV-2026-0019',2),
('2026-11-08 09:10:00','CONVERSION','DOCUMENT','46','Devis DEV-2026-0016 converti en facture brouillon',3),
('2026-11-08 09:40:00','EMISSION','DOCUMENT','FAC-2026-0016','Émission de la facture FAC-2026-0016',3),
('2026-11-08 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0017','Règlement de 1394400 FCFA (MOBILE_MONEY)',3),
('2026-11-09 08:20:00','CONNEXION','UTILISATEUR','2','Connexion réussie',2),
('2026-11-09 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0018','Règlement de 1266903 FCFA (VIREMENT)',3),
('2026-11-09 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0019','Règlement de 930007 FCFA (MOBILE_MONEY)',3),
('2026-11-10 09:30:00','EMISSION','DOCUMENT','DEV-2026-0020','Émission du devis DEV-2026-0020',2),
('2026-11-11 09:10:00','CONVERSION','DOCUMENT','47','Devis DEV-2026-0017 converti en facture brouillon',3),
('2026-11-11 09:40:00','EMISSION','DOCUMENT','FAC-2026-0017','Émission de la facture FAC-2026-0017',3),
('2026-11-12 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0020','Règlement de 252810 FCFA (CHEQUE)',3),
('2026-11-13 09:30:00','EMISSION','DOCUMENT','DEV-2026-0021','Émission du devis DEV-2026-0021',2),
('2026-11-14 09:10:00','CONVERSION','DOCUMENT','48','Devis DEV-2026-0018 converti en facture brouillon',3),
('2026-11-14 09:40:00','EMISSION','DOCUMENT','FAC-2026-0018','Émission de la facture FAC-2026-0018',3),
('2026-11-15 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0021','Règlement de 498554 FCFA (ESPECES)',3),
('2026-11-16 09:30:00','EMISSION','DOCUMENT','DEV-2026-0022','Émission du devis DEV-2026-0022',2),
('2026-11-19 09:30:00','EMISSION','DOCUMENT','DEV-2026-0023','Émission du devis DEV-2026-0023',2),
('2026-11-19 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0022','Règlement de 422562 FCFA (VIREMENT)',3),
('2026-11-22 09:30:00','EMISSION','DOCUMENT','DEV-2026-0024','Émission du devis DEV-2026-0024',2),
('2026-11-22 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0023','Règlement de 1274133 FCFA (MOBILE_MONEY)',3),
('2026-11-23 10:45:00','CONNEXION','UTILISATEUR','3','Connexion réussie',3),
('2026-11-25 09:30:00','EMISSION','DOCUMENT','DEV-2026-0025','Émission du devis DEV-2026-0025',2),
('2026-11-25 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0024','Règlement de 465003 FCFA (VIREMENT)',3),
('2026-11-28 09:30:00','EMISSION','DOCUMENT','DEV-2026-0026','Émission du devis DEV-2026-0026',2),
('2026-11-28 15:00:00','REGLEMENT','REGLEMENT','REG-2026-0025','Règlement de 126405 FCFA (MOBILE_MONEY)',3),
('2026-12-01 08:00:00','CONNEXION','UTILISATEUR','1','Connexion réussie',1),
('2026-12-01 09:30:00','EMISSION','DOCUMENT','DEV-2026-0027','Émission du devis DEV-2026-0027',2),
('2026-12-10 08:15:00','CONNEXION','UTILISATEUR','2','Connexion réussie',2),
('2026-12-15 13:30:00','CONNEXION','UTILISATEUR','3','Connexion réussie',3);

-- #####################  06_roles.sql  #####################
-- =====================================================================
-- 06_roles.sql : rôles SQL et compte applicatif non super-utilisateur
--                (EBD-10, S3.9). L'application se connecte avec
--                app_factures, jamais avec root.
-- CHANGEZ le mot de passe ci-dessous et recopiez-le dans .env (hors Git).
-- =====================================================================
SET NAMES utf8mb4;

CREATE ROLE IF NOT EXISTS 'r_admin', 'r_commercial', 'r_comptable';

-- Administrateur : DML complet et exécution des procédures (aucun DDL, aucun GRANT)
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON factures_devis.* TO 'r_admin';

-- Commercial : clients, catalogue (lecture), devis ; pas de règlement ni de facture émise
GRANT SELECT ON factures_devis.* TO 'r_commercial';
GRANT INSERT, UPDATE, DELETE ON factures_devis.CLIENT   TO 'r_commercial';
GRANT INSERT, UPDATE, DELETE ON factures_devis.ADRESSE  TO 'r_commercial';
GRANT INSERT, UPDATE, DELETE ON factures_devis.DOCUMENT TO 'r_commercial';
GRANT INSERT, UPDATE, DELETE ON factures_devis.DEVIS    TO 'r_commercial';
GRANT INSERT, UPDATE, DELETE ON factures_devis.SECTION  TO 'r_commercial';
GRANT INSERT, UPDATE, DELETE ON factures_devis.LIGNE    TO 'r_commercial';
GRANT INSERT ON factures_devis.JOURNAL TO 'r_commercial';
GRANT EXECUTE ON PROCEDURE factures_devis.emettre_document TO 'r_commercial';
GRANT EXECUTE ON PROCEDURE factures_devis.dupliquer_devis  TO 'r_commercial';

-- Comptable : factures, avoirs, règlements
GRANT SELECT ON factures_devis.* TO 'r_comptable';
GRANT INSERT, UPDATE, DELETE ON factures_devis.DOCUMENT TO 'r_comptable';
GRANT INSERT, UPDATE, DELETE ON factures_devis.FACTURE  TO 'r_comptable';
GRANT INSERT, UPDATE, DELETE ON factures_devis.AVOIR    TO 'r_comptable';
GRANT INSERT, UPDATE, DELETE ON factures_devis.SECTION  TO 'r_comptable';
GRANT INSERT, UPDATE, DELETE ON factures_devis.LIGNE    TO 'r_comptable';
GRANT INSERT ON factures_devis.REGLEMENT TO 'r_comptable';
GRANT INSERT ON factures_devis.JOURNAL   TO 'r_comptable';
GRANT EXECUTE ON factures_devis.* TO 'r_comptable';

-- Compte de l'application : mêmes droits que r_admin
CREATE USER IF NOT EXISTS 'app_factures'@'%' IDENTIFIED BY 'ChangeMe_2026!';
GRANT 'r_admin' TO 'app_factures'@'%';
SET DEFAULT ROLE 'r_admin' TO 'app_factures'@'%';

-- #####################  05_requetes_metier.sql  #####################
-- =====================================================================
-- 05_requetes_metier.sql : 3 index avec EXPLAIN avant/après (EBD-09)
--                          et 10 requêtes métier commentées (EBD-13)
-- À exécuter UNE SEULE FOIS après reset_db (les index seraient en double).
-- =====================================================================
SET NAMES utf8mb4;
USE factures_devis;

-- ---------------------------------------------------------------------
-- A. INDEX (EXPLAIN avant, création, EXPLAIN après)
-- ---------------------------------------------------------------------
-- Index 1 : liste des documents filtrée par type, statut et période (écran E06)
EXPLAIN SELECT id_document, numero FROM DOCUMENT
 WHERE type_document = 'FACTURE' AND statut = 'EMISE' AND date_emission >= '2026-11-01';
CREATE INDEX idx_document_type_statut_date ON DOCUMENT (type_document, statut, date_emission);
EXPLAIN SELECT id_document, numero FROM DOCUMENT
 WHERE type_document = 'FACTURE' AND statut = 'EMISE' AND date_emission >= '2026-11-01';

-- Index 2 : recherche des clients par nom (autocomplétion, écran E04)
EXPLAIN SELECT code_client, nom_client FROM CLIENT WHERE nom_client LIKE 'Soc%';
CREATE INDEX idx_client_nom ON CLIENT (nom_client);
EXPLAIN SELECT code_client, nom_client FROM CLIENT WHERE nom_client LIKE 'Soc%';

-- NB : sur 25 lignes l'optimiseur préfère parfois le balayage complet ; pour montrer l'index,
--      ajoutez USE INDEX (idx_reglement_date) à la requête « après » ou testez sur plus de données.
-- Index 3 : règlements d'une période (tableau de bord, encaissements du mois)
EXPLAIN SELECT SUM(montant) FROM REGLEMENT WHERE date_reglement BETWEEN '2026-11-01' AND '2026-11-30';
CREATE INDEX idx_reglement_date ON REGLEMENT (date_reglement);
EXPLAIN SELECT SUM(montant) FROM REGLEMENT WHERE date_reglement BETWEEN '2026-11-01' AND '2026-11-30';

-- ---------------------------------------------------------------------
-- B. REQUÊTES MÉTIER
-- ---------------------------------------------------------------------

-- Q1. Chiffre d'affaires TTC par mois : factures émises moins avoirs émis
SELECT DATE_FORMAT(d.date_emission, '%Y-%m') AS mois,
       SUM(CASE WHEN d.type_document = 'FACTURE' THEN t.total_ttc ELSE -t.total_ttc END) AS ca_ttc
FROM DOCUMENT d JOIN v_totaux_document t ON t.id_document = d.id_document
WHERE d.type_document IN ('FACTURE','AVOIR') AND d.statut <> 'BROUILLON'
GROUP BY mois ORDER BY mois;

-- Q2. Top 5 des clients par chiffre d'affaires TTC (factures non annulées)
SELECT c.code_client, c.nom_client, SUM(t.total_ttc) AS ca_ttc
FROM DOCUMENT d JOIN v_totaux_document t ON t.id_document = d.id_document
JOIN CLIENT c ON c.code_client = d.code_client
WHERE d.type_document = 'FACTURE' AND d.statut IN ('EMISE','PART_PAYEE','PAYEE')
GROUP BY c.code_client, c.nom_client ORDER BY ca_ttc DESC LIMIT 5;

-- Q3. Devis envoyés en attente de réponse depuis plus de 15 jours (tableau de bord)
SELECT d.numero, c.nom_client, d.date_emission, DATEDIFF(CURDATE(), d.date_emission) AS jours_attente
FROM DOCUMENT d JOIN CLIENT c ON c.code_client = d.code_client
WHERE d.type_document = 'DEVIS' AND d.statut = 'ENVOYE' AND DATEDIFF(CURDATE(), d.date_emission) > 15
ORDER BY jours_attente DESC;

-- Q4. Factures échues et impayées
SELECT r.numero, c.nom_client, r.date_echeance, r.reste_a_payer, DATEDIFF(CURDATE(), r.date_echeance) AS jours_retard
FROM v_reste_a_payer r JOIN CLIENT c ON c.code_client = r.code_client
WHERE r.reste_a_payer > 0 AND r.date_echeance < CURDATE()
ORDER BY jours_retard DESC;

-- Q5. Reste à payer cumulé par client
SELECT c.code_client, c.nom_client, SUM(r.reste_a_payer) AS total_du
FROM v_reste_a_payer r JOIN CLIENT c ON c.code_client = r.code_client
GROUP BY c.code_client, c.nom_client HAVING total_du > 0 ORDER BY total_du DESC;

-- Q6. Taux de transformation des devis émis en factures
SELECT COUNT(*) AS devis_emis,
       SUM(statut = 'ACCEPTE') AS devis_acceptes,
       ROUND(100 * SUM(statut = 'ACCEPTE') / COUNT(*), 1) AS taux_acceptation_pct
FROM DOCUMENT WHERE type_document = 'DEVIS' AND statut <> 'BROUILLON';

-- Q7. Chiffre d'affaires HT brut par famille d'articles (factures non annulées)
SELECT f.libelle_famille, SUM(m.montant_ht) AS ca_ht_brut
FROM v_lignes_montant m
JOIN DOCUMENT d ON d.id_document = m.id_document AND d.type_document = 'FACTURE' AND d.statut IN ('EMISE','PART_PAYEE','PAYEE')
JOIN ARTICLE a ON a.ref_article = m.ref_article
JOIN FAMILLE f ON f.code_famille = a.code_famille
GROUP BY f.code_famille, f.libelle_famille ORDER BY ca_ht_brut DESC;

-- Q8. Articles du catalogue jamais facturés
SELECT a.ref_article, a.designation
FROM ARTICLE a
WHERE NOT EXISTS (SELECT 1 FROM LIGNE l JOIN DOCUMENT d ON d.id_document = l.id_document
                   WHERE l.ref_article = a.ref_article AND d.type_document = 'FACTURE')
ORDER BY a.ref_article;

-- Q9. Activité par utilisateur et par type d'action (journal d'audit)
SELECT u.login, j.action, COUNT(*) AS nb_actions
FROM JOURNAL j JOIN UTILISATEUR u ON u.id_utilisateur = j.id_utilisateur
GROUP BY u.login, j.action ORDER BY u.login, nb_actions DESC;

-- Q10. Encaissements par mois et par mode de paiement
SELECT DATE_FORMAT(date_reglement, '%Y-%m') AS mois, mode_paiement, COUNT(*) AS nb, SUM(montant) AS total
FROM REGLEMENT GROUP BY mois, mode_paiement ORDER BY mois, total DESC;
