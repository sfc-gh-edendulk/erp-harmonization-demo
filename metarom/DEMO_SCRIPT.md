# Script de Demo - Alpine Flavors

## Contexte

Cette demo s'adresse a Metarom (CIO: Solange Pieters) dans le cadre de la presentation Snowflake + dbt du 24 septembre. Elle illustre comment Snowflake resout leurs problemes concrets :
- ETL maison dysfonctionnel, 1 personne a temps plein sur les flux
- KPIs dans les mauvaises bases, double maintenance
- Aucune visibilite supply chain en temps reel
- Pas de BI operationnelle

## Personnages

- **Alpine Flavors** : division aromes et caramels du groupe Alpine Iced Bakes (calque de Metarom)
- **3 systemes legacy** : SQL Server (production), MariaDB (R&D), ERP JSON (commercial)
- **Agent IA** : l'assistant intelligence formulation

---

## Deroulement (20 minutes)

### Introduction (2 min)

> "Imaginez une entreprise comme la votre : un fabricant d'aromes et de caramels, en croissance, present dans plusieurs pays. Comme vous, elle a grandi par ses produits, pas par son SI. Resultat : 3 systemes qui ne se parlent pas, 1 personne a plein temps sur les flux, et zero visibilite operationnelle."

Montrer la slide 2 (le defi).

> "Ce qu'on va vous montrer en 15 minutes, c'est comment Snowflake transforme cette situation en 3 etapes : consolider, anticiper, innover."

---

### Acte 1 : Consolider (5 min)

**Objectif** : montrer que les donnees arrivent et s'harmonisent automatiquement.

1. Ouvrir Snowsight, montrer les 3 schemas RAW :
   - `RAW_SQLSERVER` : "Voila la production. Des tables en francais, snake_case. Ca vous parle."
   - `RAW_MARIADB` : "Voila la R&D. Des abbreviations partout, cd_form, cd_ing, lib_ing..."
   - `RAW_ERP_JSON` : "Et le commercial. Du JSON imbrique. commandeId, lignes, montantTotalEur..."

2. Montrer un Dynamic Table :
   ```sql
   SELECT * FROM FLAVORS_INTEGRATION.DIM_INGREDIENT LIMIT 20;
   ```
   > "Ce que vous voyez ici, c'est le resultat automatique. Snowflake a unifie les 3 sources en une dimension propre, enrichie, sans qu'on ait ecrit une seule ligne d'orchestration."

3. Montrer le refresh :
   > "Si je change une donnee dans SQL Server, le Dynamic Table se met a jour tout seul. Zero cron, zero batch du weekend, zero intervention humaine."

4. (Optionnel) Montrer le dbt project :
   > "Pour vos 2 data engineers qui arrivent, la meme logique existe en dbt : version control, tests, CI/CD, documentation. Les deux approches coexistent."

---

### Acte 2 : Anticiper (5 min)

**Objectif** : montrer la valeur metier du modele unifie.

1. Ouvrir le Dashboard Streamlit (onglet "Risque Supply Chain") :
   > "Voila ce que vous n'avez jamais eu : un score de risque par ingredient. La vanille Madagascar est a 72/100 - fournisseur lointain, prix volatil, utilise dans 14 formulations."

2. Montrer la saisonnalite des prix :
   ```sql
   SELECT mois, prix_marche_eur_kg
   FROM RAW_MARIADB.PRIX_MARCHE
   WHERE cd_ing = 'ING001'
   ORDER BY mois;
   ```
   > "La vanille, c'est +35% entre septembre et decembre chaque annee. Avec cette donnee consolidee, vous pouvez anticiper vos achats au T2 au lieu de subir au T4."

3. Montrer la rotation des stocks (onglet "Rotation des Stocks") :
   > "Et ici, les lots proches de la peremption. Plus de surprise en ouvrant le frigo."

---

### Acte 3 : Innover (8 min)

**Objectif** : le "wow" - l'agent IA qui raisonne sur les donnees metier.

1. Ouvrir l'agent (Snowflake Intelligence ou Snowsight) :

   **Question 1 (WHAT)** :
   > Taper : "Quelles formulations actives sont menacees par la hausse du prix de la vanille au T4 ?"

   L'agent va :
   - Identifier les 14 formulations utilisant de la vanille
   - Les classer par exposition (% vanille x volume x CA)
   - Nommer les plus critiques (Caramel Vanille Bourbon, Arome Vanille Premium)

   > "L'agent a croise la R&D (compositions), les achats (prix marche), et le commercial (CA par formulation). 3 systemes, une reponse."

2. **Question 2 (WHY)** :
   > Taper : "Quel fournisseur est le plus expose et quels clients sont concernes ?"

   L'agent va :
   - Identifier FRN001 (Vanilles de Madagascar) comme principal fournisseur
   - Lister les clients impactes (Danone, Haagen-Dazs, Biscuiterie Saint-Michel)
   - Donner le CA expose

3. **Question 3 (HOW + ACTION)** :
   > Taper : "Propose des alternatives de reformulation pour reduire notre dependance et redige un brief pour le responsable achats"

   L'agent va :
   - Proposer ING030 (arome vanille WONF) comme substitut partiel
   - Suggerer ING016 (Tahiti) pour diversifier les sources
   - Generer un brief structure avec les chiffres

   > "En 30 secondes, l'agent a fait ce qui prendrait 2 jours a un analyste qui doit fouiller dans 3 systemes."

---

### Conclusion (2 min)

Montrer la slide 9 (ROI) puis la slide 10 (Prochaines etapes).

> "Ce qu'on vous propose, c'est une plateforme unique qui repond a vos 3 criteres : scalable avec vos applications, maitrise des donnees qui transitent, vraie plateforme data. Pas un assemblage best-of-breed de plus."

> "Phase 1 : on connecte SQL Server et MariaDB. Phase 2 : le dashboard est en production. Phase 3 : l'agent et les autres sources. Et vos 2 data engineers qui arrivent auront un cadre dbt pret a l'emploi."

---

## Questions frequentes (FAQ)

**"Combien ca coute ?"**
> Snowflake facture a l'usage. Pour ce volume de donnees et ce nombre d'utilisateurs, compter la consommation en credits par rapport au cout actuel de l'ETP + licences ETL + maintenance.

**"Et la securite des donnees ?"**
> Chiffrement de bout en bout, donnees en France/UE (region Azure France Central ou AWS Paris), conformite RGPD native. Row-level security pour que chaque equipe ne voie que ses donnees.

**"On peut commencer petit ?"**
> Oui. Phase 1 c'est 2 connecteurs Openflow + le modele de base. Vous voyez de la valeur des la premiere semaine.

**"Et Tableau ?"**
> Tableau se connecte nativement a Snowflake. Vos rapports existants continuent de fonctionner, alimentes par des donnees propres au lieu de SQL Server.

**"Pourquoi pas Databricks ?"**
> Snowflake est une plateforme complete : ingestion (Openflow), transformation, IA (Cortex), dashboards (Streamlit), tout dans un seul produit. Pas besoin d'assembler 5 outils.
