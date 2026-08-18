-- ============================================================================
-- Alpine Flavors: Deploiement du dashboard Streamlit
-- ============================================================================
-- Deploie le tableau de bord operations (5 onglets, francais, graphiques Altair)
-- comme objet STREAMLIT natif dans Snowflake.
-- ============================================================================

USE DATABASE ALPINE_ICED;
USE SCHEMA FLAVORS_CONSUMPTION;

-- ============================================================================
-- Etape 1 : Stage pour les fichiers de l'application
-- ============================================================================
CREATE STAGE IF NOT EXISTS STREAMLIT_STAGE
    DIRECTORY = (ENABLE = TRUE)
    COMMENT = 'Stage pour le dashboard Alpine Flavors';

-- ============================================================================
-- Etape 2 : Uploader les fichiers (depuis le terminal, pas SQL)
-- ============================================================================
/*
Depuis metarom/streamlit/ :

    snow stage copy flavors_dashboard.py \
        @ALPINE_ICED.FLAVORS_CONSUMPTION.STREAMLIT_STAGE/flavors \
        --overwrite -c <votre-connexion>

    snow stage copy environment.yml \
        @ALPINE_ICED.FLAVORS_CONSUMPTION.STREAMLIT_STAGE/flavors \
        --overwrite -c <votre-connexion>

Alternative : glisser-deposer les fichiers depuis Snowsight (Data > Stages).
*/

-- Verifier que les fichiers sont bien la
LS @STREAMLIT_STAGE/flavors;

-- ============================================================================
-- Etape 3 : Creer l'objet STREAMLIT
-- ============================================================================
CREATE OR REPLACE STREAMLIT FLAVORS_DASHBOARD
    ROOT_LOCATION = '@ALPINE_ICED.FLAVORS_CONSUMPTION.STREAMLIT_STAGE/flavors'
    MAIN_FILE = 'flavors_dashboard.py'
    QUERY_WAREHOUSE = COMPUTE_WH
    TITLE = 'Alpine Flavors - Pilotage Operations'
    COMMENT = 'Tableau de bord operations division Aromes et Caramels - demo Metarom';

-- ============================================================================
-- Etape 4 : Droits d'acces
-- ============================================================================
-- Adapter le nom du role selon votre environnement
GRANT USAGE ON STREAMLIT FLAVORS_DASHBOARD TO ROLE ALPINE_ICED_ROLE;
GRANT READ ON STAGE STREAMLIT_STAGE TO ROLE ALPINE_ICED_ROLE;

-- ============================================================================
-- Etape 5 : Verifier
-- ============================================================================
SHOW STREAMLITS IN SCHEMA FLAVORS_CONSUMPTION;

-- L'URL se trouve dans Snowsight : Projects > Streamlit > FLAVORS_DASHBOARD
-- ou via la colonne url_id du resultat de SHOW STREAMLITS.

-- ============================================================================
-- Contenu du dashboard
-- ============================================================================
/*
Onglet 1 - Vue d'ensemble
  5 KPIs + barres horizontales du CA par formulation coloriees par niveau de
  risque + donut de repartition du risque + table des formulations critiques.

Onglet 2 - Risque Supply Chain
  Nuage de points score de risque vs nombre de formulations (taille = volatilite
  du prix). Le coin superieur droit est la zone de danger.
  Courbes de saisonnalite des prix marche (vanille T4, framboise ete, agrumes hiver).
  Top 12 des ingredients les plus risques.

Onglet 3 - Rotation des Stocks
  Valeur du stock par statut (RUPTURE_IMMINENTE, STOCK_BAS, NORMAL, SURSTOCK,
  DORMANT) + lots proches de la peremption.

Onglet 4 - Fournisseurs
  Cartographie fiabilite vs delai de livraison, taille = dependance.
  Bas-droite = fournisseur peu fiable et lointain.

Onglet 5 - Pipeline R&D
  Innovation vs performance sensorielle, portefeuille par type de produit,
  derniers resultats de laboratoire.
*/
