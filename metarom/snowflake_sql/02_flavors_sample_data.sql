-- ============================================================================
-- Alpine Flavors Division: Sample Data
-- ============================================================================
-- Realistic synthetic data mimicking a French flavor/caramel manufacturer.
-- - Pareto: 20% of ingredients appear in 80% of formulations
-- - Seasonal pricing: vanilla peaks Q4, raspberry summer, citrus winter
-- - Correlated risk: unreliable suppliers have longer lead times
-- - French names, realistic origins (Grasse, Madagascar, Cote d'Ivoire)
-- ============================================================================

USE ROLE ALPINE_ICED_ROLE;
USE WAREHOUSE ALPINE_ICED_WH;
USE DATABASE ALPINE_ICED;

-- ============================================================================
-- FOURNISSEURS (Suppliers)
-- ============================================================================
USE SCHEMA RAW_SQLSERVER;

INSERT INTO FOURNISSEUR VALUES
('FRN001', 'Vanilles de Madagascar SARL', 'Madagascar', 'Antsirabe', 'Vakinankaratra', 45, 7.2, 'VANILLE', 'Jean-Baptiste Rakoto', 'jb.rakoto@vanmada.mg', TRUE, '2018-03-15'),
('FRN002', 'Grasse Aromes SAS', 'France', 'Grasse', 'Provence-Alpes-Cote d Azur', 5, 9.1, 'ESSENCES', 'Marie-Claire Dupont', 'mc.dupont@grasse-aromes.fr', TRUE, '2015-06-20'),
('FRN003', 'Cacao Premium Cote d Ivoire', 'Cote d Ivoire', 'Abidjan', 'Lagunes', 30, 7.8, 'CACAO', 'Kouame Assie', 'k.assie@cacaopremium.ci', TRUE, '2017-01-10'),
('FRN004', 'Sucreries du Nord', 'France', 'Cambrai', 'Hauts-de-France', 3, 9.5, 'SUCRE', 'Philippe Martin', 'p.martin@sucreriesnord.fr', TRUE, '2012-09-01'),
('FRN005', 'Tahiti Vanilla Cooperative', 'Polynesie Francaise', 'Papeete', 'Iles du Vent', 60, 6.5, 'VANILLE', 'Teiva Manuia', 't.manuia@tahitivanilla.pf', TRUE, '2019-11-20'),
('FRN006', 'Frutas del Sol SA', 'Espagne', 'Valencia', 'Comunidad Valenciana', 7, 8.4, 'FRUITS', 'Carmen Rodriguez', 'c.rodriguez@frutasdelsol.es', TRUE, '2016-04-12'),
('FRN007', 'Nordic Dairy Ingredients', 'Danemark', 'Aarhus', 'Midtjylland', 8, 9.0, 'LAITIER', 'Lars Nielsen', 'l.nielsen@nordicdairy.dk', TRUE, '2014-02-28'),
('FRN008', 'Epices Orient Express', 'Turquie', 'Istanbul', 'Marmara', 15, 7.5, 'EPICES', 'Mehmet Yilmaz', 'm.yilmaz@orientepices.tr', TRUE, '2020-08-05'),
('FRN009', 'Beurre Grand Cru Normandie', 'France', 'Isigny-sur-Mer', 'Normandie', 2, 9.8, 'LAITIER', 'Jacques Lefevre', 'j.lefevre@bgcnormandie.fr', TRUE, '2010-01-15'),
('FRN010', 'Agro Essences Maroc', 'Maroc', 'Meknes', 'Fes-Meknes', 12, 7.0, 'ESSENCES', 'Youssef Benali', 'y.benali@agroessences.ma', TRUE, '2021-03-22'),
('FRN011', 'Caribbean Rum Extracts Ltd', 'Martinique', 'Fort-de-France', 'Martinique', 20, 8.2, 'ALCOOL', 'Antoine Cesaire', 'a.cesaire@caribrum.mq', TRUE, '2019-05-10'),
('FRN012', 'Sicilia Agrumi SpA', 'Italie', 'Catane', 'Sicile', 6, 8.8, 'AGRUMES', 'Giuseppe Ferrara', 'g.ferrara@siciliaagrumi.it', TRUE, '2013-07-18'),
('FRN013', 'Noisettes du Piemont', 'Italie', 'Alba', 'Piemont', 8, 9.2, 'FRUITS_SEC', 'Andrea Rossi', 'a.rossi@noisettespi.it', TRUE, '2016-11-30'),
('FRN014', 'Gommes et Texturants SAS', 'France', 'Lyon', 'Auvergne-Rhone-Alpes', 4, 9.3, 'TEXTURANT', 'Sophie Bernard', 's.bernard@gommestex.fr', TRUE, '2011-08-25'),
('FRN015', 'Colorants Naturels Bio', 'France', 'Toulouse', 'Occitanie', 5, 8.7, 'COLORANT', 'Luc Gauthier', 'l.gauthier@colorantsbio.fr', TRUE, '2018-02-14'),
('FRN016', 'Malaisie Palm Oils Sdn Bhd', 'Malaisie', 'Kuala Lumpur', 'Selangor', 35, 6.8, 'HUILE', 'Ahmad Ismail', 'a.ismail@mypalmoils.my', TRUE, '2020-01-07'),
('FRN017', 'Sel de Guerande Cooperative', 'France', 'Guerande', 'Pays de la Loire', 3, 9.6, 'MINERAL', 'Yann Le Goff', 'y.legoff@selguerande.fr', TRUE, '2009-04-20'),
('FRN018', 'Indian Spice Trading Co', 'Inde', 'Kochi', 'Kerala', 25, 7.3, 'EPICES', 'Priya Nair', 'p.nair@indianspice.in', TRUE, '2017-09-12'),
('FRN019', 'Extractos Cafe Colombia', 'Colombie', 'Medellin', 'Antioquia', 28, 7.6, 'CAFE', 'Carlos Mejia', 'c.mejia@extractoscafe.co', TRUE, '2019-06-01'),
('FRN020', 'Balkan Roses Distillery', 'Bulgarie', 'Kazanlak', 'Stara Zagora', 10, 8.0, 'ESSENCES', 'Ivana Petrova', 'i.petrova@balkanroses.bg', TRUE, '2022-01-15');

-- ============================================================================
-- INGREDIENTS (Raw Materials)
-- ============================================================================
-- Core ingredients (Pareto head: these appear in 80% of formulations)
INSERT INTO INGREDIENT VALUES
('ING001', 'Extrait de vanille Bourbon', 'VANILLE', 'EXTRAIT', 'Madagascar', 'FRN001', 'KG', 285.00, 365, 'FRAIS', 'BIO', FALSE, TRUE, '2018-03-20'),
('ING002', 'Sucre cristallise blanc', 'SUCRE', 'CRISTALLISE', 'France', 'FRN004', 'KG', 0.85, 730, 'AMBIANT', 'CONV', FALSE, TRUE, '2012-09-05'),
('ING003', 'Beurre de cacao', 'CACAO', 'BEURRE', 'Cote d Ivoire', 'FRN003', 'KG', 8.50, 365, 'FRAIS', 'UTZ', FALSE, TRUE, '2017-01-15'),
('ING004', 'Creme fraiche 35%', 'LAITIER', 'CREME', 'France', 'FRN009', 'KG', 3.20, 21, 'REFRIGERE', 'AOP', TRUE, TRUE, '2010-01-20'),
('ING005', 'Glucose liquide DE42', 'SUCRE', 'GLUCOSE', 'France', 'FRN004', 'KG', 1.10, 545, 'AMBIANT', 'CONV', FALSE, TRUE, '2012-09-05'),
('ING006', 'Poudre de cacao 22-24%', 'CACAO', 'POUDRE', 'Cote d Ivoire', 'FRN003', 'KG', 4.20, 545, 'AMBIANT', 'UTZ', FALSE, TRUE, '2017-02-10'),
('ING007', 'Beurre doux 82% AOP', 'LAITIER', 'BEURRE', 'France', 'FRN009', 'KG', 7.80, 60, 'REFRIGERE', 'AOP', TRUE, TRUE, '2010-01-20'),
('ING008', 'Sel fin de Guerande', 'MINERAL', 'SEL', 'France', 'FRN017', 'KG', 2.40, 1825, 'AMBIANT', 'IGP', FALSE, TRUE, '2009-04-25'),
('ING009', 'Lecithine de tournesol', 'TEXTURANT', 'EMULSIFIANT', 'France', 'FRN014', 'KG', 5.60, 365, 'AMBIANT', 'BIO', FALSE, TRUE, '2011-09-01'),
('ING010', 'Arome naturel caramel', 'AROME', 'NATUREL', 'France', 'FRN002', 'KG', 45.00, 365, 'AMBIANT', 'NAT', FALSE, TRUE, '2015-06-25'),
-- Seasonal/specialty ingredients (Pareto tail)
('ING011', 'Pulpe de framboise IQF', 'FRUIT', 'PULPE', 'France', 'FRN006', 'KG', 12.50, 365, 'CONGELE', 'BIO', FALSE, TRUE, '2016-04-15'),
('ING012', 'Huile essentielle de citron', 'AGRUME', 'HE', 'Italie', 'FRN012', 'KG', 35.00, 545, 'AMBIANT', 'NAT', FALSE, TRUE, '2013-07-20'),
('ING013', 'Extrait de cafe Arabica', 'CAFE', 'EXTRAIT', 'Colombie', 'FRN019', 'KG', 22.00, 365, 'AMBIANT', 'FAIR', FALSE, TRUE, '2019-06-10'),
('ING014', 'Pate de noisette du Piemont', 'FRUIT_SEC', 'PATE', 'Italie', 'FRN013', 'KG', 18.50, 180, 'FRAIS', 'IGP', TRUE, TRUE, '2016-12-05'),
('ING015', 'Eau de fleur d oranger', 'ESSENCES', 'HYDROLAT', 'Maroc', 'FRN010', 'KG', 28.00, 365, 'AMBIANT', 'NAT', FALSE, TRUE, '2021-03-25'),
('ING016', 'Vanille Tahiti Grand Cru', 'VANILLE', 'GOUSSE', 'Polynesie Francaise', 'FRN005', 'KG', 520.00, 365, 'FRAIS', 'BIO', FALSE, TRUE, '2019-12-01'),
('ING017', 'Rhum vieux agricole', 'ALCOOL', 'RHUM', 'Martinique', 'FRN011', 'L', 15.00, 1825, 'AMBIANT', 'AOC', FALSE, TRUE, '2019-05-15'),
('ING018', 'Gomme xanthane', 'TEXTURANT', 'EPAISSISSANT', 'France', 'FRN014', 'KG', 12.00, 730, 'AMBIANT', 'CONV', FALSE, TRUE, '2011-09-01'),
('ING019', 'Poudre de lait ecreme', 'LAITIER', 'POUDRE', 'Danemark', 'FRN007', 'KG', 3.80, 365, 'AMBIANT', 'CONV', TRUE, TRUE, '2014-03-01'),
('ING020', 'Caramel colorant E150a', 'COLORANT', 'CARAMEL', 'France', 'FRN015', 'KG', 6.50, 545, 'AMBIANT', 'CONV', FALSE, TRUE, '2018-02-20'),
('ING021', 'Huile de palme fractionnee', 'HUILE', 'VEGETALE', 'Malaisie', 'FRN016', 'KG', 1.80, 365, 'AMBIANT', 'RSPO', FALSE, TRUE, '2020-01-10'),
('ING022', 'Cannelle de Ceylan moulue', 'EPICE', 'POUDRE', 'Inde', 'FRN018', 'KG', 14.00, 365, 'AMBIANT', 'BIO', FALSE, TRUE, '2017-09-15'),
('ING023', 'Eau de rose concentree', 'ESSENCES', 'HYDROLAT', 'Bulgarie', 'FRN020', 'KG', 65.00, 365, 'AMBIANT', 'BIO', FALSE, TRUE, '2022-01-20'),
('ING024', 'Zeste d orange confite', 'AGRUME', 'CONFIT', 'Espagne', 'FRN006', 'KG', 8.90, 180, 'AMBIANT', 'NAT', FALSE, TRUE, '2016-05-01'),
('ING025', 'Feve Tonka moulue', 'EPICE', 'POUDRE', 'Bresil', 'FRN018', 'KG', 95.00, 365, 'AMBIANT', 'CONV', FALSE, TRUE, '2020-06-15'),
('ING026', 'Sirop de glucose-fructose', 'SUCRE', 'SIROP', 'France', 'FRN004', 'KG', 0.95, 545, 'AMBIANT', 'CONV', FALSE, TRUE, '2012-10-01'),
('ING027', 'Lait concentre sucre', 'LAITIER', 'CONCENTRE', 'France', 'FRN009', 'KG', 2.80, 365, 'AMBIANT', 'CONV', TRUE, TRUE, '2010-02-01'),
('ING028', 'Praline amande-noisette', 'FRUIT_SEC', 'PRALINE', 'France', 'FRN002', 'KG', 14.50, 180, 'FRAIS', 'CONV', TRUE, TRUE, '2015-07-01'),
('ING029', 'Extrait de malt d orge', 'CEREALE', 'EXTRAIT', 'France', 'FRN004', 'KG', 3.50, 365, 'AMBIANT', 'CONV', TRUE, TRUE, '2013-01-15'),
('ING030', 'Arome naturel vanille WONF', 'AROME', 'NATUREL', 'France', 'FRN002', 'KG', 78.00, 365, 'AMBIANT', 'NAT', FALSE, TRUE, '2015-07-10');

-- ============================================================================
-- FORMULATIONS (R&D Schema - RAW_MARIADB)
-- ============================================================================
USE SCHEMA RAW_MARIADB;

INSERT INTO FORMULE VALUES
('FORM001', 'Caramel Beurre Sale Tradition', 'CARAMEL', 'BEURRE_SALE', 3, '2020-01-15', '2024-06-10', 'ACTIVE', 'Biscuiterie Saint-Michel', 'Dr. Aurelie Moreau', 'Best-seller depuis 2020', 8.5),
('FORM002', 'Arome Vanille Premium', 'AROME', 'VANILLE', 5, '2019-06-01', '2025-01-20', 'ACTIVE', 'Danone Dairy', 'Dr. Aurelie Moreau', 'Version reformulee pour clean label', 9.0),
('FORM003', 'Fourrage Chocolat Noisette', 'FOURRAGE', 'CHOCOLAT', 2, '2021-03-10', '2023-11-15', 'ACTIVE', 'Ferrero France', 'Marc Dubois', 'Nutriscore B cible', 7.8),
('FORM004', 'Caramel Liquide Patissier', 'CARAMEL', 'LIQUIDE', 4, '2018-09-20', '2024-03-05', 'ACTIVE', 'Pasquier', 'Dr. Aurelie Moreau', 'Usage industriel grande echelle', 7.0),
('FORM005', 'Arome Framboise Naturel', 'AROME', 'FRUIT', 2, '2022-05-12', '2024-08-30', 'ACTIVE', 'Innocent Drinks', 'Sophie Laurent', 'Pour gamme smoothies', 8.2),
('FORM006', 'Caramel Vanille Bourbon', 'CARAMEL', 'VANILLE', 3, '2020-11-03', '2025-02-14', 'ACTIVE', 'Haagen-Dazs', 'Dr. Aurelie Moreau', 'Haute concentration vanille', 9.2),
('FORM007', 'Arome Cafe Torrefie Intense', 'AROME', 'CAFE', 1, '2023-01-20', '2023-09-10', 'ACTIVE', 'Nespresso', 'Marc Dubois', 'Profil torrefaction foncee', 8.0),
('FORM008', 'Fourrage Caramel Pomme', 'FOURRAGE', 'FRUIT', 2, '2021-08-15', '2024-04-22', 'ACTIVE', 'McDonalds France', 'Sophie Laurent', 'Chausson aux pommes', 7.5),
('FORM009', 'Nappage Chocolat Brillant', 'NAPPAGE', 'CHOCOLAT', 3, '2019-04-01', '2024-12-01', 'ACTIVE', 'Bel Groupe', 'Marc Dubois', 'Texture miroir', 8.8),
('FORM010', 'Caramel Fleur de Sel', 'CARAMEL', 'PREMIUM', 2, '2022-02-28', '2024-07-15', 'ACTIVE', 'Pierre Herme', 'Dr. Aurelie Moreau', 'Gamme prestige', 9.5),
('FORM011', 'Arome Citron Sicile', 'AROME', 'AGRUME', 1, '2023-06-10', '2024-01-20', 'ACTIVE', 'Orangina Schweppes', 'Sophie Laurent', 'Boisson gazeuse', 7.8),
('FORM012', 'Fourrage Praline Rose', 'FOURRAGE', 'PRALINE', 2, '2021-10-05', '2024-05-18', 'ACTIVE', 'Voisin Chocolatier', 'Marc Dubois', 'Specialite lyonnaise', 8.5),
('FORM013', 'Caramel Rhum Raisin', 'CARAMEL', 'ALCOOL', 1, '2023-09-15', '2024-02-28', 'ACTIVE', 'Carte d Or', 'Dr. Aurelie Moreau', 'Edition limitee hiver', 8.0),
('FORM014', 'Arome Fleur d Oranger', 'AROME', 'FLORAL', 2, '2022-04-20', '2024-11-10', 'ACTIVE', 'Brioche Pasquier', 'Sophie Laurent', 'Brioches et viennoiseries', 7.2),
('FORM015', 'Nappage Caramel Onctueux', 'NAPPAGE', 'CARAMEL', 3, '2020-07-01', '2025-03-01', 'ACTIVE', 'McDonald s France', 'Marc Dubois', 'Sundae et McFlurry', 7.0),
('FORM016', 'Arome Tonka Vanille', 'AROME', 'EPICE', 1, '2024-01-10', '2024-06-15', 'ACTIVE', 'Maison du Chocolat', 'Dr. Aurelie Moreau', 'Collection automne 2024', 9.0),
('FORM017', 'Caramel Mou Traditionnel', 'CARAMEL', 'MOU', 5, '2017-03-01', '2024-08-20', 'ACTIVE', 'Carambar', 'Marc Dubois', 'Recette historique', 6.5),
('FORM018', 'Fourrage Fruit de la Passion', 'FOURRAGE', 'FRUIT', 1, '2023-11-20', '2024-04-10', 'ACTIVE', 'Picard Surgeles', 'Sophie Laurent', 'Gamme desserts exotiques', 8.3),
('FORM019', 'Arome Rose Litchi', 'AROME', 'FLORAL', 1, '2024-03-05', '2024-07-20', 'EN_TEST', 'Maison Laduree', 'Sophie Laurent', 'Macaron collection ete', 8.7),
('FORM020', 'Caramel Vegan Coco', 'CARAMEL', 'VEGETAL', 1, '2024-02-14', '2024-09-01', 'EN_TEST', 'Alpro', 'Dr. Aurelie Moreau', 'Sans produit laitier', 8.0);

-- Compositions (recipe lines) - Pareto: ING001-ING010 appear repeatedly
INSERT INTO COMPOSITION VALUES
-- FORM001: Caramel Beurre Sale Tradition
('FORM001', 'ING002', 25.0, 35.0, 30.0, 'BASE_SUCRE', FALSE, NULL, 1),
('FORM001', 'ING004', 20.0, 28.0, 24.0, 'ONCTUOSITE', FALSE, NULL, 2),
('FORM001', 'ING007', 15.0, 20.0, 18.0, 'GOUT_BEURRE', FALSE, NULL, 3),
('FORM001', 'ING005', 10.0, 15.0, 12.0, 'TEXTURE', TRUE, 'GLUCOSE', 4),
('FORM001', 'ING008', 1.0, 2.5, 1.8, 'EXHAUSTEUR', FALSE, NULL, 5),
('FORM001', 'ING009', 0.2, 0.5, 0.3, 'EMULSIFIANT', TRUE, 'LECITHINE', 6),
('FORM001', 'ING001', 0.5, 1.5, 1.0, 'AROME', FALSE, NULL, 7),
-- FORM002: Arome Vanille Premium
('FORM002', 'ING001', 35.0, 45.0, 40.0, 'BASE_AROME', FALSE, NULL, 1),
('FORM002', 'ING016', 10.0, 15.0, 12.0, 'NOTE_TETE', FALSE, NULL, 2),
('FORM002', 'ING005', 20.0, 30.0, 25.0, 'SUPPORT', TRUE, 'GLUCOSE', 3),
('FORM002', 'ING030', 5.0, 10.0, 8.0, 'RENFORT', TRUE, 'VANILLE_ALT', 4),
-- FORM003: Fourrage Chocolat Noisette
('FORM003', 'ING003', 20.0, 30.0, 25.0, 'BASE_CHOCOLAT', FALSE, NULL, 1),
('FORM003', 'ING006', 10.0, 15.0, 12.0, 'CACAO', FALSE, NULL, 2),
('FORM003', 'ING014', 15.0, 25.0, 20.0, 'NOISETTE', FALSE, NULL, 3),
('FORM003', 'ING002', 15.0, 20.0, 18.0, 'SUCRE', FALSE, NULL, 4),
('FORM003', 'ING021', 8.0, 12.0, 10.0, 'TEXTURE', TRUE, 'HUILE', 5),
('FORM003', 'ING009', 0.3, 0.8, 0.5, 'EMULSIFIANT', TRUE, 'LECITHINE', 6),
-- FORM004: Caramel Liquide Patissier
('FORM004', 'ING002', 40.0, 50.0, 45.0, 'BASE_SUCRE', FALSE, NULL, 1),
('FORM004', 'ING005', 20.0, 30.0, 25.0, 'TEXTURE', TRUE, 'GLUCOSE', 2),
('FORM004', 'ING010', 5.0, 10.0, 8.0, 'AROME', FALSE, NULL, 3),
('FORM004', 'ING020', 1.0, 3.0, 2.0, 'COULEUR', TRUE, 'COLORANT', 4),
('FORM004', 'ING008', 0.5, 1.5, 1.0, 'EXHAUSTEUR', FALSE, NULL, 5),
-- FORM005: Arome Framboise Naturel
('FORM005', 'ING011', 40.0, 55.0, 48.0, 'BASE_FRUIT', FALSE, NULL, 1),
('FORM005', 'ING002', 15.0, 25.0, 20.0, 'SUCRE', FALSE, NULL, 2),
('FORM005', 'ING005', 10.0, 15.0, 12.0, 'SUPPORT', TRUE, 'GLUCOSE', 3),
('FORM005', 'ING018', 0.2, 0.5, 0.3, 'TEXTURE', TRUE, 'GOMME', 4),
-- FORM006: Caramel Vanille Bourbon
('FORM006', 'ING002', 30.0, 38.0, 34.0, 'BASE_SUCRE', FALSE, NULL, 1),
('FORM006', 'ING004', 18.0, 25.0, 22.0, 'ONCTUOSITE', FALSE, NULL, 2),
('FORM006', 'ING001', 5.0, 10.0, 8.0, 'AROME_PRINCIPAL', FALSE, NULL, 3),
('FORM006', 'ING016', 2.0, 5.0, 3.0, 'NOTE_TETE', FALSE, NULL, 4),
('FORM006', 'ING005', 12.0, 18.0, 15.0, 'TEXTURE', TRUE, 'GLUCOSE', 5),
('FORM006', 'ING007', 8.0, 12.0, 10.0, 'GOUT_BEURRE', FALSE, NULL, 6),
-- FORM007: Arome Cafe Torrefie
('FORM007', 'ING013', 45.0, 55.0, 50.0, 'BASE_CAFE', FALSE, NULL, 1),
('FORM007', 'ING005', 20.0, 30.0, 25.0, 'SUPPORT', TRUE, 'GLUCOSE', 2),
('FORM007', 'ING010', 3.0, 8.0, 5.0, 'NOTE_CARAMEL', TRUE, 'AROME_ALT', 3),
-- FORM010: Caramel Fleur de Sel
('FORM010', 'ING002', 28.0, 35.0, 32.0, 'BASE_SUCRE', FALSE, NULL, 1),
('FORM010', 'ING004', 20.0, 26.0, 23.0, 'ONCTUOSITE', FALSE, NULL, 2),
('FORM010', 'ING007', 12.0, 18.0, 15.0, 'GOUT_BEURRE', FALSE, NULL, 3),
('FORM010', 'ING008', 2.0, 4.0, 3.0, 'SEL_SIGNATURE', FALSE, NULL, 4),
('FORM010', 'ING001', 1.0, 3.0, 2.0, 'AROME', FALSE, NULL, 5),
('FORM010', 'ING005', 10.0, 15.0, 12.0, 'TEXTURE', TRUE, 'GLUCOSE', 6),
-- FORM016: Arome Tonka Vanille
('FORM016', 'ING025', 15.0, 25.0, 20.0, 'NOTE_TONKA', FALSE, NULL, 1),
('FORM016', 'ING001', 25.0, 35.0, 30.0, 'BASE_VANILLE', FALSE, NULL, 2),
('FORM016', 'ING005', 20.0, 30.0, 25.0, 'SUPPORT', TRUE, 'GLUCOSE', 3),
('FORM016', 'ING022', 2.0, 5.0, 3.0, 'EPICE', TRUE, 'CANNELLE', 4);

-- Ingredient specifications (R&D reference)
INSERT INTO INGREDIENT_SPEC VALUES
('ING001', 'Extrait vanille Bourbon Madagascar', 'VANILLE', 'Madagascar', 'BIO/ECOCERT', 'NON', 365, 'Frais 4-8C, abri lumiere', 'https://intranet/ft/ING001.pdf'),
('ING002', 'Sucre cristallise blanc rafine', 'SUCRE', 'France (betterave)', 'CONV', 'NON', 730, 'Ambiant sec', 'https://intranet/ft/ING002.pdf'),
('ING003', 'Beurre de cacao deodorise', 'CACAO', 'Cote d Ivoire', 'UTZ', 'NON', 365, 'Frais 15-18C', 'https://intranet/ft/ING003.pdf'),
('ING004', 'Creme fraiche liquide 35% MG', 'LAITIER', 'France (Normandie)', 'AOP Isigny', 'LAIT', 21, 'Refrigere 2-4C', 'https://intranet/ft/ING004.pdf'),
('ING005', 'Glucose liquide DE42', 'SUCRE', 'France', 'CONV', 'NON', 545, 'Ambiant', 'https://intranet/ft/ING005.pdf'),
('ING006', 'Cacao poudre 22-24% MG', 'CACAO', 'Cote d Ivoire', 'UTZ', 'NON', 545, 'Ambiant sec', 'https://intranet/ft/ING006.pdf'),
('ING007', 'Beurre doux 82% MG', 'LAITIER', 'France (Normandie)', 'AOP Isigny', 'LAIT', 60, 'Refrigere 2-6C', 'https://intranet/ft/ING007.pdf'),
('ING008', 'Sel fin de Guerande', 'MINERAL', 'France (Loire-Atlantique)', 'IGP', 'NON', 1825, 'Ambiant sec', 'https://intranet/ft/ING008.pdf'),
('ING009', 'Lecithine de tournesol E322', 'TEXTURANT', 'France', 'BIO', 'NON', 365, 'Ambiant sec', 'https://intranet/ft/ING009.pdf'),
('ING010', 'Arome naturel caramel', 'AROME', 'France (Grasse)', 'NAT/EU', 'NON', 365, 'Ambiant', 'https://intranet/ft/ING010.pdf'),
('ING011', 'Pulpe framboise IQF', 'FRUIT', 'France (Val de Loire)', 'BIO', 'NON', 365, 'Congele -18C', 'https://intranet/ft/ING011.pdf'),
('ING012', 'HE citron Sicile pressee froid', 'AGRUME', 'Italie (Sicile)', 'NAT', 'NON', 545, 'Ambiant abri lumiere', 'https://intranet/ft/ING012.pdf'),
('ING013', 'Extrait cafe Arabica concentre', 'CAFE', 'Colombie', 'FAIR TRADE', 'NON', 365, 'Ambiant', 'https://intranet/ft/ING013.pdf'),
('ING014', 'Pate noisette Piemont IGP', 'FRUIT_SEC', 'Italie (Piemont)', 'IGP', 'FRUITS_COQUE', 180, 'Frais 10-15C', 'https://intranet/ft/ING014.pdf'),
('ING015', 'Eau fleur oranger distillee', 'ESSENCES', 'Maroc (Vallee du Dades)', 'NAT', 'NON', 365, 'Ambiant', 'https://intranet/ft/ING015.pdf'),
('ING016', 'Vanille Tahiti gousse fendue', 'VANILLE', 'Polynesie Francaise', 'BIO', 'NON', 365, 'Frais sous vide', 'https://intranet/ft/ING016.pdf'),
('ING025', 'Feve Tonka moulue qualite patisserie', 'EPICE', 'Bresil (Para)', 'CONV', 'NON', 365, 'Ambiant sec', 'https://intranet/ft/ING025.pdf'),
('ING030', 'Arome vanille WONF support propylene', 'AROME', 'France (Grasse)', 'NAT/WONF', 'NON', 365, 'Ambiant', 'https://intranet/ft/ING030.pdf');

-- Market prices (seasonal curves)
-- Vanilla: peaks Q4 (Christmas demand), lowest in Q2
-- Raspberry: peaks summer (harvest dependent), lowest winter
-- Citrus: peaks winter, lowest summer
INSERT INTO PRIX_MARCHE
SELECT cd_ing, mois, prix, var, vol, 'ISTA Market Index'
FROM (
    -- Vanilla prices (high volatility, Q4 peak)
    SELECT 'ING001' AS cd_ing, DATE_FROM_PARTS(y.yr, m.mo, 1) AS mois,
        285.00 * (1 + 0.15 * SIN(3.14159 * (m.mo - 3) / 6) + (UNIFORM(-5, 5, RANDOM()) / 100.0)) AS prix,
        15.0 * SIN(3.14159 * (m.mo - 3) / 6) + UNIFORM(-3, 3, RANDOM()) AS var,
        CASE WHEN m.mo BETWEEN 9 AND 12 THEN 8.5 ELSE 5.2 END AS vol
    FROM (SELECT 2023 AS yr UNION ALL SELECT 2024 UNION ALL SELECT 2025) y,
         (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS mo FROM TABLE(GENERATOR(ROWCOUNT => 12))) m
    WHERE NOT (y.yr = 2025 AND m.mo > 9)
    UNION ALL
    -- Raspberry (summer peak)
    SELECT 'ING011', DATE_FROM_PARTS(y.yr, m.mo, 1),
        12.50 * (1 + 0.20 * SIN(3.14159 * (m.mo - 1) / 6) + (UNIFORM(-3, 3, RANDOM()) / 100.0)),
        20.0 * SIN(3.14159 * (m.mo - 1) / 6) + UNIFORM(-2, 2, RANDOM()),
        CASE WHEN m.mo BETWEEN 5 AND 8 THEN 7.0 ELSE 3.5 END
    FROM (SELECT 2023 AS yr UNION ALL SELECT 2024 UNION ALL SELECT 2025) y,
         (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS mo FROM TABLE(GENERATOR(ROWCOUNT => 12))) m
    WHERE NOT (y.yr = 2025 AND m.mo > 9)
    UNION ALL
    -- Citrus (winter peak)
    SELECT 'ING012', DATE_FROM_PARTS(y.yr, m.mo, 1),
        35.00 * (1 - 0.12 * SIN(3.14159 * (m.mo - 1) / 6) + (UNIFORM(-2, 2, RANDOM()) / 100.0)),
        -12.0 * SIN(3.14159 * (m.mo - 1) / 6) + UNIFORM(-2, 2, RANDOM()),
        CASE WHEN m.mo BETWEEN 10 AND 2 THEN 6.0 ELSE 3.0 END
    FROM (SELECT 2023 AS yr UNION ALL SELECT 2024 UNION ALL SELECT 2025) y,
         (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS mo FROM TABLE(GENERATOR(ROWCOUNT => 12))) m
    WHERE NOT (y.yr = 2025 AND m.mo > 9)
    UNION ALL
    -- Cacao (steady with slight Q1 peak)
    SELECT 'ING003', DATE_FROM_PARTS(y.yr, m.mo, 1),
        8.50 * (1 + 0.08 * COS(3.14159 * (m.mo - 1) / 6) + (UNIFORM(-2, 2, RANDOM()) / 100.0)),
        8.0 * COS(3.14159 * (m.mo - 1) / 6) + UNIFORM(-1, 1, RANDOM()),
        4.0
    FROM (SELECT 2023 AS yr UNION ALL SELECT 2024 UNION ALL SELECT 2025) y,
         (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS mo FROM TABLE(GENERATOR(ROWCOUNT => 12))) m
    WHERE NOT (y.yr = 2025 AND m.mo > 9)
    UNION ALL
    -- Vanilla Tahiti (extreme volatility, same seasonal as ING001 but amplified)
    SELECT 'ING016', DATE_FROM_PARTS(y.yr, m.mo, 1),
        520.00 * (1 + 0.25 * SIN(3.14159 * (m.mo - 3) / 6) + (UNIFORM(-8, 8, RANDOM()) / 100.0)),
        25.0 * SIN(3.14159 * (m.mo - 3) / 6) + UNIFORM(-5, 5, RANDOM()),
        CASE WHEN m.mo BETWEEN 9 AND 12 THEN 12.0 ELSE 7.0 END
    FROM (SELECT 2023 AS yr UNION ALL SELECT 2024 UNION ALL SELECT 2025) y,
         (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS mo FROM TABLE(GENERATOR(ROWCOUNT => 12))) m
    WHERE NOT (y.yr = 2025 AND m.mo > 9)
);

-- Lab results
INSERT INTO RESULTAT_LABO VALUES
('LAB001', 'FORM001', '2024-05-15', 'SENSORIEL', 8.7, TRUE, 'C', 'Notes beurre prononcees, equilibre sucre-sale excellent', 'T. Mercier', TRUE),
('LAB002', 'FORM001', '2024-06-10', 'STABILITE', 9.0, TRUE, NULL, 'Stable 12 mois a 20C, pas de separation de phase', 'A. Blanc', TRUE),
('LAB003', 'FORM002', '2025-01-10', 'SENSORIEL', 9.2, TRUE, NULL, 'Vanille ronde, pas d amertume, longueur en bouche', 'T. Mercier', TRUE),
('LAB004', 'FORM002', '2025-01-20', 'REGLEMENTAIRE', 9.5, TRUE, 'A', 'Conforme reg EU aromes naturels 1334/2008', 'P. Girard', TRUE),
('LAB005', 'FORM003', '2023-11-10', 'SENSORIEL', 7.5, TRUE, 'B', 'Noisette presente mais chocolat domine, reequilibrer', 'T. Mercier', TRUE),
('LAB006', 'FORM005', '2024-08-20', 'SENSORIEL', 8.4, TRUE, NULL, 'Framboise authentique, acidite bien maitrisee', 'T. Mercier', TRUE),
('LAB007', 'FORM006', '2025-02-10', 'SENSORIEL', 9.3, TRUE, NULL, 'Vanille Bourbon dominante, caramel en fond, exceptionnel', 'T. Mercier', TRUE),
('LAB008', 'FORM010', '2024-07-10', 'SENSORIEL', 9.6, TRUE, NULL, 'Fleur de sel perceptible en finale, longueur remarquable', 'T. Mercier', TRUE),
('LAB009', 'FORM016', '2024-06-15', 'SENSORIEL', 8.8, TRUE, NULL, 'Tonka subtile, vanille en soutien, original et elegant', 'T. Mercier', TRUE),
('LAB010', 'FORM019', '2024-07-15', 'SENSORIEL', 8.2, FALSE, NULL, 'Rose trop dominante, reequilibrer ratio rose/litchi', 'T. Mercier', FALSE),
('LAB011', 'FORM020', '2024-08-25', 'SENSORIEL', 7.8, TRUE, NULL, 'Texture proche du laitier mais note coco perceptible', 'T. Mercier', FALSE),
('LAB012', 'FORM020', '2024-09-01', 'REGLEMENTAIRE', 8.0, TRUE, 'B', 'Conforme vegan, sans allergene laitier confirme', 'P. Girard', TRUE);

-- ============================================================================
-- COMMERCIAL DATA (JSON ERP)
-- ============================================================================
USE SCHEMA RAW_ERP_JSON;

-- Clients
INSERT INTO CLIENT (raw_json) SELECT PARSE_JSON(col) FROM VALUES
('{"clientId":"CLI001","raisonSociale":"Biscuiterie Saint-Michel","pays":"France","ville":"Contres","segment":"INDUSTRIE_BISCUIT","contactPrincipal":{"nom":"Durand","prenom":"Laurent","email":"l.durand@st-michel.fr"},"ca_annuel_eur":2800000,"actif":true}'),
('{"clientId":"CLI002","raisonSociale":"Danone Dairy France","pays":"France","ville":"Paris","segment":"INDUSTRIE_LAITIER","contactPrincipal":{"nom":"Petit","prenom":"Isabelle","email":"i.petit@danone.com"},"ca_annuel_eur":4200000,"actif":true}'),
('{"clientId":"CLI003","raisonSociale":"Ferrero France SAS","pays":"France","ville":"Mont-Saint-Aignan","segment":"INDUSTRIE_CONFISERIE","contactPrincipal":{"nom":"Ricci","prenom":"Marco","email":"m.ricci@ferrero.com"},"ca_annuel_eur":3500000,"actif":true}'),
('{"clientId":"CLI004","raisonSociale":"Pasquier SA","pays":"France","ville":"Les Cerqueux","segment":"INDUSTRIE_BVP","contactPrincipal":{"nom":"Moreau","prenom":"Christophe","email":"c.moreau@pasquier.fr"},"ca_annuel_eur":1800000,"actif":true}'),
('{"clientId":"CLI005","raisonSociale":"Innocent Drinks France","pays":"France","ville":"Paris","segment":"INDUSTRIE_BOISSON","contactPrincipal":{"nom":"Leroy","prenom":"Emma","email":"e.leroy@innocentdrinks.fr"},"ca_annuel_eur":950000,"actif":true}'),
('{"clientId":"CLI006","raisonSociale":"Haagen-Dazs France","pays":"France","ville":"Paris","segment":"INDUSTRIE_GLACE","contactPrincipal":{"nom":"Nguyen","prenom":"Linh","email":"l.nguyen@generalmills.com"},"ca_annuel_eur":2100000,"actif":true}'),
('{"clientId":"CLI007","raisonSociale":"Nespresso France","pays":"France","ville":"Paris","segment":"INDUSTRIE_BOISSON","contactPrincipal":{"nom":"Martin","prenom":"Paul","email":"p.martin@nespresso.com"},"ca_annuel_eur":1200000,"actif":true}'),
('{"clientId":"CLI008","raisonSociale":"McDonald s France","pays":"France","ville":"Guyancourt","segment":"RESTAURATION","contactPrincipal":{"nom":"Bernard","prenom":"Sylvie","email":"s.bernard@fr.mcd.com"},"ca_annuel_eur":5600000,"actif":true}'),
('{"clientId":"CLI009","raisonSociale":"Bel Groupe","pays":"France","ville":"Paris","segment":"INDUSTRIE_LAITIER","contactPrincipal":{"nom":"Roux","prenom":"Antoine","email":"a.roux@groupe-bel.com"},"ca_annuel_eur":1500000,"actif":true}'),
('{"clientId":"CLI010","raisonSociale":"Pierre Herme Paris","pays":"France","ville":"Paris","segment":"ARTISAN_PREMIUM","contactPrincipal":{"nom":"Tanaka","prenom":"Yuki","email":"y.tanaka@pierreherme.com"},"ca_annuel_eur":680000,"actif":true}'),
('{"clientId":"CLI011","raisonSociale":"Orangina Schweppes","pays":"France","ville":"Colombes","segment":"INDUSTRIE_BOISSON","contactPrincipal":{"nom":"Fabre","prenom":"Julien","email":"j.fabre@orangina-schweppes.com"},"ca_annuel_eur":1100000,"actif":true}'),
('{"clientId":"CLI012","raisonSociale":"Picard Surgeles","pays":"France","ville":"Fontainebleau","segment":"DISTRIBUTION","contactPrincipal":{"nom":"Leclerc","prenom":"Marie","email":"m.leclerc@picard.fr"},"ca_annuel_eur":750000,"actif":true}')
AS t(col);

-- Commercial orders (with nested line items)
INSERT INTO COMMANDE_CLIENT (raw_json) SELECT PARSE_JSON(col) FROM VALUES
('{"commandeId":"CMD2024-001","clientId":"CLI001","dateCommande":"2024-01-15","dateLivraisonSouhaitee":"2024-02-10","lignes":[{"formuleRef":"FORM001","quantiteKg":500,"prixUnitaireEur":12.50},{"formuleRef":"FORM004","quantiteKg":1200,"prixUnitaireEur":4.80}],"montantTotalEur":12050,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-002","clientId":"CLI002","dateCommande":"2024-01-22","dateLivraisonSouhaitee":"2024-02-15","lignes":[{"formuleRef":"FORM002","quantiteKg":800,"prixUnitaireEur":28.00}],"montantTotalEur":22400,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-003","clientId":"CLI003","dateCommande":"2024-02-05","dateLivraisonSouhaitee":"2024-03-01","lignes":[{"formuleRef":"FORM003","quantiteKg":2000,"prixUnitaireEur":9.80},{"formuleRef":"FORM009","quantiteKg":600,"prixUnitaireEur":11.20}],"montantTotalEur":26320,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-004","clientId":"CLI006","dateCommande":"2024-02-20","dateLivraisonSouhaitee":"2024-03-15","lignes":[{"formuleRef":"FORM006","quantiteKg":400,"prixUnitaireEur":18.50}],"montantTotalEur":7400,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-005","clientId":"CLI008","dateCommande":"2024-03-01","dateLivraisonSouhaitee":"2024-03-20","lignes":[{"formuleRef":"FORM015","quantiteKg":5000,"prixUnitaireEur":5.20},{"formuleRef":"FORM008","quantiteKg":3000,"prixUnitaireEur":7.80}],"montantTotalEur":49400,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-006","clientId":"CLI007","dateCommande":"2024-03-15","dateLivraisonSouhaitee":"2024-04-10","lignes":[{"formuleRef":"FORM007","quantiteKg":300,"prixUnitaireEur":22.00}],"montantTotalEur":6600,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-007","clientId":"CLI010","dateCommande":"2024-04-02","dateLivraisonSouhaitee":"2024-04-20","lignes":[{"formuleRef":"FORM010","quantiteKg":50,"prixUnitaireEur":35.00},{"formuleRef":"FORM016","quantiteKg":30,"prixUnitaireEur":42.00}],"montantTotalEur":3010,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-008","clientId":"CLI005","dateCommande":"2024-04-18","dateLivraisonSouhaitee":"2024-05-10","lignes":[{"formuleRef":"FORM005","quantiteKg":600,"prixUnitaireEur":15.00}],"montantTotalEur":9000,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-009","clientId":"CLI001","dateCommande":"2024-05-10","dateLivraisonSouhaitee":"2024-06-01","lignes":[{"formuleRef":"FORM001","quantiteKg":800,"prixUnitaireEur":12.50},{"formuleRef":"FORM017","quantiteKg":2000,"prixUnitaireEur":3.80}],"montantTotalEur":17600,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-010","clientId":"CLI011","dateCommande":"2024-05-25","dateLivraisonSouhaitee":"2024-06-15","lignes":[{"formuleRef":"FORM011","quantiteKg":1000,"prixUnitaireEur":18.00}],"montantTotalEur":18000,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-011","clientId":"CLI008","dateCommande":"2024-06-10","dateLivraisonSouhaitee":"2024-07-01","lignes":[{"formuleRef":"FORM015","quantiteKg":6000,"prixUnitaireEur":5.20},{"formuleRef":"FORM008","quantiteKg":4000,"prixUnitaireEur":7.80}],"montantTotalEur":62400,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-012","clientId":"CLI002","dateCommande":"2024-07-05","dateLivraisonSouhaitee":"2024-07-25","lignes":[{"formuleRef":"FORM002","quantiteKg":1200,"prixUnitaireEur":28.00}],"montantTotalEur":33600,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-013","clientId":"CLI004","dateCommande":"2024-07-20","dateLivraisonSouhaitee":"2024-08-10","lignes":[{"formuleRef":"FORM004","quantiteKg":3000,"prixUnitaireEur":4.80},{"formuleRef":"FORM014","quantiteKg":500,"prixUnitaireEur":14.00}],"montantTotalEur":21400,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-014","clientId":"CLI006","dateCommande":"2024-08-12","dateLivraisonSouhaitee":"2024-09-01","lignes":[{"formuleRef":"FORM006","quantiteKg":600,"prixUnitaireEur":18.50},{"formuleRef":"FORM010","quantiteKg":200,"prixUnitaireEur":35.00}],"montantTotalEur":18100,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-015","clientId":"CLI003","dateCommande":"2024-09-05","dateLivraisonSouhaitee":"2024-09-25","lignes":[{"formuleRef":"FORM003","quantiteKg":2500,"prixUnitaireEur":9.80},{"formuleRef":"FORM012","quantiteKg":400,"prixUnitaireEur":16.50}],"montantTotalEur":31100,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-016","clientId":"CLI008","dateCommande":"2024-09-20","dateLivraisonSouhaitee":"2024-10-10","lignes":[{"formuleRef":"FORM015","quantiteKg":8000,"prixUnitaireEur":5.20},{"formuleRef":"FORM008","quantiteKg":5000,"prixUnitaireEur":7.80}],"montantTotalEur":80600,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-017","clientId":"CLI001","dateCommande":"2024-10-01","dateLivraisonSouhaitee":"2024-10-20","lignes":[{"formuleRef":"FORM001","quantiteKg":1500,"prixUnitaireEur":12.50},{"formuleRef":"FORM013","quantiteKg":300,"prixUnitaireEur":20.00}],"montantTotalEur":24750,"statut":"LIVREE","commercial":"Dupont"}'),
('{"commandeId":"CMD2024-018","clientId":"CLI012","dateCommande":"2024-10-15","dateLivraisonSouhaitee":"2024-11-05","lignes":[{"formuleRef":"FORM018","quantiteKg":400,"prixUnitaireEur":16.00}],"montantTotalEur":6400,"statut":"LIVREE","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-019","clientId":"CLI002","dateCommande":"2024-11-10","dateLivraisonSouhaitee":"2024-12-01","lignes":[{"formuleRef":"FORM002","quantiteKg":1500,"prixUnitaireEur":28.00},{"formuleRef":"FORM006","quantiteKg":300,"prixUnitaireEur":18.50}],"montantTotalEur":47550,"statut":"EN_COURS","commercial":"Garcia"}'),
('{"commandeId":"CMD2024-020","clientId":"CLI010","dateCommande":"2024-11-25","dateLivraisonSouhaitee":"2024-12-15","lignes":[{"formuleRef":"FORM010","quantiteKg":80,"prixUnitaireEur":35.00},{"formuleRef":"FORM016","quantiteKg":60,"prixUnitaireEur":42.00}],"montantTotalEur":5320,"statut":"EN_COURS","commercial":"Garcia"}')
AS t(col);

-- Invoices
INSERT INTO FACTURE (raw_json) SELECT PARSE_JSON(col) FROM VALUES
('{"factureId":"FAC2024-001","commandeRef":"CMD2024-001","montantHT":12050.00,"tva":2410.00,"montantTTC":14460.00,"dateEmission":"2024-02-12","dateEcheance":"2024-03-12","statut":"PAYEE"}'),
('{"factureId":"FAC2024-002","commandeRef":"CMD2024-002","montantHT":22400.00,"tva":4480.00,"montantTTC":26880.00,"dateEmission":"2024-02-18","dateEcheance":"2024-03-18","statut":"PAYEE"}'),
('{"factureId":"FAC2024-003","commandeRef":"CMD2024-003","montantHT":26320.00,"tva":5264.00,"montantTTC":31584.00,"dateEmission":"2024-03-04","dateEcheance":"2024-04-04","statut":"PAYEE"}'),
('{"factureId":"FAC2024-004","commandeRef":"CMD2024-004","montantHT":7400.00,"tva":1480.00,"montantTTC":8880.00,"dateEmission":"2024-03-18","dateEcheance":"2024-04-18","statut":"PAYEE"}'),
('{"factureId":"FAC2024-005","commandeRef":"CMD2024-005","montantHT":49400.00,"tva":9880.00,"montantTTC":59280.00,"dateEmission":"2024-03-22","dateEcheance":"2024-04-22","statut":"PAYEE"}'),
('{"factureId":"FAC2024-006","commandeRef":"CMD2024-006","montantHT":6600.00,"tva":1320.00,"montantTTC":7920.00,"dateEmission":"2024-04-12","dateEcheance":"2024-05-12","statut":"PAYEE"}'),
('{"factureId":"FAC2024-007","commandeRef":"CMD2024-007","montantHT":3010.00,"tva":602.00,"montantTTC":3612.00,"dateEmission":"2024-04-22","dateEcheance":"2024-05-22","statut":"PAYEE"}'),
('{"factureId":"FAC2024-008","commandeRef":"CMD2024-008","montantHT":9000.00,"tva":1800.00,"montantTTC":10800.00,"dateEmission":"2024-05-12","dateEcheance":"2024-06-12","statut":"PAYEE"}'),
('{"factureId":"FAC2024-009","commandeRef":"CMD2024-009","montantHT":17600.00,"tva":3520.00,"montantTTC":21120.00,"dateEmission":"2024-06-03","dateEcheance":"2024-07-03","statut":"PAYEE"}'),
('{"factureId":"FAC2024-010","commandeRef":"CMD2024-010","montantHT":18000.00,"tva":3600.00,"montantTTC":21600.00,"dateEmission":"2024-06-17","dateEcheance":"2024-07-17","statut":"PAYEE"}'),
('{"factureId":"FAC2024-011","commandeRef":"CMD2024-011","montantHT":62400.00,"tva":12480.00,"montantTTC":74880.00,"dateEmission":"2024-07-03","dateEcheance":"2024-08-03","statut":"PAYEE"}'),
('{"factureId":"FAC2024-012","commandeRef":"CMD2024-012","montantHT":33600.00,"tva":6720.00,"montantTTC":40320.00,"dateEmission":"2024-07-27","dateEcheance":"2024-08-27","statut":"PAYEE"}'),
('{"factureId":"FAC2024-013","commandeRef":"CMD2024-013","montantHT":21400.00,"tva":4280.00,"montantTTC":25680.00,"dateEmission":"2024-08-12","dateEcheance":"2024-09-12","statut":"PAYEE"}'),
('{"factureId":"FAC2024-014","commandeRef":"CMD2024-014","montantHT":18100.00,"tva":3620.00,"montantTTC":21720.00,"dateEmission":"2024-09-03","dateEcheance":"2024-10-03","statut":"PAYEE"}'),
('{"factureId":"FAC2024-015","commandeRef":"CMD2024-015","montantHT":31100.00,"tva":6220.00,"montantTTC":37320.00,"dateEmission":"2024-09-27","dateEcheance":"2024-10-27","statut":"PAYEE"}'),
('{"factureId":"FAC2024-016","commandeRef":"CMD2024-016","montantHT":80600.00,"tva":16120.00,"montantTTC":96720.00,"dateEmission":"2024-10-12","dateEcheance":"2024-11-12","statut":"PAYEE"}'),
('{"factureId":"FAC2024-017","commandeRef":"CMD2024-017","montantHT":24750.00,"tva":4950.00,"montantTTC":29700.00,"dateEmission":"2024-10-22","dateEcheance":"2024-11-22","statut":"EN_RETARD"}'),
('{"factureId":"FAC2024-018","commandeRef":"CMD2024-018","montantHT":6400.00,"tva":1280.00,"montantTTC":7680.00,"dateEmission":"2024-11-07","dateEcheance":"2024-12-07","statut":"EN_ATTENTE"}'),
('{"factureId":"FAC2024-019","commandeRef":"CMD2024-019","montantHT":47550.00,"tva":9510.00,"montantTTC":57060.00,"dateEmission":"2024-12-03","dateEcheance":"2025-01-03","statut":"EN_ATTENTE"}'),
('{"factureId":"FAC2024-020","commandeRef":"CMD2024-020","montantHT":5320.00,"tva":1064.00,"montantTTC":6384.00,"dateEmission":"2024-12-17","dateEcheance":"2025-01-17","statut":"EN_ATTENTE"}')
AS t(col);

-- ============================================================================
-- PRODUCTION DATA (SQL Server schema)
-- ============================================================================
USE SCHEMA RAW_SQLSERVER;

-- Machines
INSERT INTO MACHINE_PROD VALUES
('MACH01', 'Cuiseur caramel continu CC-2000', 'LIGNE_A', 'CUISEUR', 500.00, '2019-03-15', '2024-08-20', 'ACTIVE'),
('MACH02', 'Melangeur planetaire MP-800', 'LIGNE_A', 'MELANGEUR', 300.00, '2018-06-10', '2024-09-15', 'ACTIVE'),
('MACH03', 'Concentrateur sous vide CSV-500', 'LIGNE_B', 'CONCENTRATEUR', 200.00, '2020-01-20', '2024-07-10', 'ACTIVE'),
('MACH04', 'Broyeur a billes BB-1200', 'LIGNE_B', 'BROYEUR', 400.00, '2017-11-05', '2024-06-25', 'ACTIVE'),
('MACH05', 'Turbine de refroidissement TR-3000', 'LIGNE_A', 'REFROIDISSEUR', 600.00, '2021-05-18', '2024-10-01', 'ACTIVE'),
('MACH06', 'Emulsionneur haute pression EHP-150', 'LIGNE_C', 'EMULSIONNEUR', 150.00, '2022-09-01', '2024-09-30', 'ACTIVE'),
('MACH07', 'Evaporateur a film mince EFM-400', 'LIGNE_C', 'EVAPORATEUR', 350.00, '2016-04-22', '2024-05-15', 'MAINTENANCE'),
('MACH08', 'Conditionneuse automatique CA-2500', 'LIGNE_D', 'CONDITIONNEUSE', 2500.00, '2023-02-14', '2024-11-01', 'ACTIVE');

-- Production orders (2024, with seasonal pattern: peak Oct-Dec for Christmas)
INSERT INTO ORDRE_PRODUCTION
SELECT
    'OP-2024-' || LPAD(ROW_NUMBER() OVER (ORDER BY random_date), 4, '0') AS id_ordre,
    formule_code,
    random_date AS date_debut,
    DATEADD('hour', duree_h, random_date) AS date_fin,
    quantite,
    machine,
    ligne,
    operateur,
    'TERMINE',
    rendement,
    'LOT-' || TO_CHAR(random_date, 'YYYYMMDD') || '-' || LPAD(ROW_NUMBER() OVER (ORDER BY random_date), 3, '0'),
    NULL
FROM (
    SELECT
        f.cd_form AS formule_code,
        DATEADD('day', UNIFORM(0, 334, RANDOM()), '2024-01-05'::TIMESTAMP_NTZ)
            + INTERVAL '8 HOURS'
            + (UNIFORM(0, 8, RANDOM()) || ' HOURS')::INTERVAL AS random_date,
        CASE
            WHEN f.type_prod = 'CARAMEL' THEN UNIFORM(200, 2000, RANDOM())
            WHEN f.type_prod = 'FOURRAGE' THEN UNIFORM(500, 3000, RANDOM())
            ELSE UNIFORM(50, 500, RANDOM())
        END::NUMBER(18,3) AS quantite,
        CASE
            WHEN f.type_prod = 'CARAMEL' THEN UNIFORM(4, 12, RANDOM())
            WHEN f.type_prod = 'FOURRAGE' THEN UNIFORM(6, 14, RANDOM())
            ELSE UNIFORM(3, 8, RANDOM())
        END AS duree_h,
        CASE
            WHEN f.type_prod = 'CARAMEL' THEN 'MACH01'
            WHEN f.type_prod = 'FOURRAGE' THEN 'MACH04'
            WHEN f.type_prod = 'NAPPAGE' THEN 'MACH03'
            ELSE 'MACH06'
        END AS machine,
        CASE
            WHEN f.type_prod IN ('CARAMEL', 'NAPPAGE') THEN 'LIGNE_A'
            WHEN f.type_prod = 'FOURRAGE' THEN 'LIGNE_B'
            ELSE 'LIGNE_C'
        END AS ligne,
        CASE UNIFORM(1, 4, RANDOM())
            WHEN 1 THEN 'J. Lemoine'
            WHEN 2 THEN 'S. Kaddouri'
            WHEN 3 THEN 'P. Nguyen'
            ELSE 'M. Fournier'
        END AS operateur,
        GREATEST(85.0, LEAST(99.5, 94.0 + NORMAL(0, 3, RANDOM())))::NUMBER(5,2) AS rendement
    FROM RAW_MARIADB.FORMULE f
    WHERE f.statut = 'ACTIVE',
    TABLE(GENERATOR(ROWCOUNT => 5)) g  -- ~5 production runs per formulation
);

-- Stock movements (entries from purchases + exits for production)
INSERT INTO STOCK_MOUVEMENT
SELECT
    'MVT-' || LPAD(ROW_NUMBER() OVER (ORDER BY dt), 5, '0'),
    ing_code,
    entrepot,
    qty,
    type_mvt,
    dt,
    'LOT-' || TO_CHAR(dt, 'YYYYMMDD') || '-' || LPAD(UNIFORM(1, 50, RANDOM()), 2, '0'),
    ref_ordre,
    CASE UNIFORM(1, 3, RANDOM()) WHEN 1 THEN 'Robot-Mag' WHEN 2 THEN 'A. Mercier' ELSE 'L. Blanc' END
FROM (
    -- Entries (purchases arriving)
    SELECT
        i.code_ingredient AS ing_code,
        CASE UNIFORM(1, 3, RANDOM()) WHEN 1 THEN 'BOVES-A' WHEN 2 THEN 'BOVES-B' ELSE 'BOVES-FRIGO' END AS entrepot,
        UNIFORM(50, 2000, RANDOM())::NUMBER(18,3) AS qty,
        'ENTREE_ACHAT' AS type_mvt,
        DATEADD('day', UNIFORM(0, 334, RANDOM()), '2024-01-02'::TIMESTAMP_NTZ) AS dt,
        'PO-' || LPAD(UNIFORM(1, 200, RANDOM()), 4, '0') AS ref_ordre
    FROM INGREDIENT i
    WHERE i.actif = TRUE,
    TABLE(GENERATOR(ROWCOUNT => 8)) g
    UNION ALL
    -- Exits (consumed in production)
    SELECT
        i.code_ingredient,
        CASE UNIFORM(1, 3, RANDOM()) WHEN 1 THEN 'BOVES-A' WHEN 2 THEN 'BOVES-B' ELSE 'BOVES-FRIGO' END,
        -1 * UNIFORM(10, 500, RANDOM())::NUMBER(18,3),
        'SORTIE_PRODUCTION',
        DATEADD('day', UNIFORM(0, 334, RANDOM()), '2024-01-05'::TIMESTAMP_NTZ),
        'OP-2024-' || LPAD(UNIFORM(1, 90, RANDOM()), 4, '0')
    FROM INGREDIENT i
    WHERE i.actif = TRUE,
    TABLE(GENERATOR(ROWCOUNT => 12)) g
);

-- Current inventory snapshot (derived from movements but with realistic state)
INSERT INTO INVENTAIRE
SELECT
    i.code_ingredient,
    ent.entrepot,
    'LOT-' || TO_CHAR(DATEADD('day', -UNIFORM(5, 90, RANDOM()), CURRENT_DATE()), 'YYYYMMDD') || '-' || LPAD(UNIFORM(1, 30, RANDOM()), 2, '0'),
    CASE
        WHEN i.famille IN ('VANILLE', 'EPICE') THEN UNIFORM(5, 80, RANDOM())
        WHEN i.famille IN ('SUCRE', 'LAITIER') THEN UNIFORM(200, 5000, RANDOM())
        ELSE UNIFORM(20, 500, RANDOM())
    END::NUMBER(18,3),
    DATEADD('day', UNIFORM(10, i.duree_vie_jours, RANDOM()), CURRENT_DATE()),
    CURRENT_TIMESTAMP(),
    CASE
        WHEN i.temp_stockage = 'CONGELE' THEN 'ZONE_FROID_NEG'
        WHEN i.temp_stockage = 'REFRIGERE' THEN 'ZONE_FROID_POS'
        WHEN i.temp_stockage = 'FRAIS' THEN 'ZONE_TEMPEREE'
        ELSE 'ZONE_AMBIANTE'
    END
FROM INGREDIENT i,
     (SELECT 'BOVES-A' AS entrepot UNION ALL SELECT 'BOVES-B' UNION ALL SELECT 'BOVES-FRIGO') ent
WHERE i.actif = TRUE
  AND (ent.entrepot != 'BOVES-FRIGO' OR i.temp_stockage IN ('CONGELE', 'REFRIGERE', 'FRAIS'));
