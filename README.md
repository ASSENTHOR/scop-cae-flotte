# SCOP CAE Flotte

Application de gestion de flotte automobile pour une entreprise d'électricité (BTP).
Interface **en français**, **responsive**, pensée d'abord pour le **smartphone**, avec un tableau de bord complet sur ordinateur.

Cette première itération livre **deux éléments** :

1. **Le schéma de base de données PostgreSQL / Supabase complet** — les 19 tables, relations, index, contraintes, sécurité par rôle (RLS), triggers d'audit et données de démonstration.
2. **Une démo web fonctionnelle** (PWA installable) centrée sur les modules **Tableau de bord** et **Véhicules**, avec la navigation vers tous les autres modules.

---

## 1. Démo web (à ouvrir tout de suite)

Fichier : `demo/index.html`

- **Ouverture rapide** : double-cliquer sur `demo/index.html` (fonctionne dans n'importe quel navigateur ; connexion internet requise pour React/Tailwind via CDN).
- **En PWA installable** (recommandé sur téléphone) : servir le dossier `demo/` en local, par ex.
  ```bash
  cd demo
  python -m http.server 8080
  ```
  puis ouvrir `http://localhost:8080` et « Installer l'application ».

Dans la démo :
- Écran de connexion avec **choix du rôle** (Administrateur, Gestionnaire de flotte, Chargé d'affaires, Conducteur, Consultation).
- **Tableau de bord** : statuts de flotte, km, consommation, coûts, commandes à planifier / en retard, prochains entretiens, documents bientôt expirés, alertes de consommation, km économisés.
- **Véhicules** : recherche, filtres par statut, cartes véhicule, **fiche véhicule complète** (caractéristiques, administratif, détention, entretiens).
- **Actions rapides mobiles** pour le rôle Conducteur (démarrer/terminer mission, plein, photo compteur, incident…).
- Les autres modules affichent leur périmètre (déjà couvert par le schéma) et arriveront dans les prochaines itérations.

> La démo utilise des données en mémoire. En production, ces écrans sont alimentés par Supabase (voir ci-dessous).

---

## 2. Base de données Supabase

Dossier : `supabase/migrations/`

| Fichier | Contenu |
|---|---|
| `0001_schema.sql` | Types énumérés, 19 tables, relations, index, numérotation auto des commandes, triggers `updated_at`. |
| `0002_rls.sql` | Row Level Security par rôle + journal d'audit automatique. |
| `0003_seed.sql` | Données de démonstration (véhicules, conducteurs, chantiers, commandes, entretiens…). |

### Tables principales
`users`, `drivers`, `vehicles`, `vehicle_assignments`, `vehicle_documents`, `odometer_readings`,
`fuel_entries`, `maintenance_operations`, `construction_sites`, `suppliers`, `orders`, `routes`,
`route_stops`, `trips`, `vehicle_positions`, `vehicle_equipment`, `incidents`, `notifications`, `audit_logs`
(+ tables de liaison `trip_orders`, `equipment_transfers`).

### Appliquer les migrations
Avec la CLI Supabase :
```bash
supabase db reset            # applique toutes les migrations du dossier
# ou manuellement dans le SQL Editor : coller 0001 puis 0002 puis 0003
```

### Sécurité par rôle (RLS)
- **administrateur / gestionnaire_flotte** : lecture/écriture complètes.
- **charge_affaires** : gère commandes, chantiers, tournées ; lecture du reste.
- **conducteur** : écrit **ses** trajets, pleins, relevés km, incidents, positions.
- **consultation** : lecture seule.
- Les **positions GPS** sont en accès restreint (données sensibles) : gestionnaires + conducteur concerné.

---

## 3. Architecture cible (production)

Stack recommandée, alignée avec le cahier des charges :

- **Next.js 14 (App Router) + TypeScript**
- **Tailwind CSS** + composants accessibles
- **Supabase** : PostgreSQL, Auth (rôles), Storage (photos compteur, tickets, documents, factures)
- **PWA** installable (`manifest.json` + `sw.js` fournis dans `demo/`)
- Cartographie **enfichable** : Google Maps / Mapbox — avec **optimisation de tournée simulée** tant que la clé API n'est pas renseignée
- Géolocalisation : téléphone **et** boîtiers GPS, zones autour du dépôt / fournisseurs / chantiers
- **Journal d'audit** + horodatage création/modification sur chaque enregistrement
- **Politique de conservation des positions GPS** configurable

### Configuration Supabase (production)
Créer un `.env.local` :
```
NEXT_PUBLIC_SUPABASE_URL=...
NEXT_PUBLIC_SUPABASE_ANON_KEY=...
# Cartographie (optionnel — optimisation simulée sans clé)
NEXT_PUBLIC_MAPBOX_TOKEN=
NEXT_PUBLIC_GOOGLE_MAPS_KEY=
```

---

## 4. Feuille de route des modules

| Ordre | Module | Statut |
|---|---|---|
| 1 | Structure de la base de données | ✅ livré |
| 2 | Authentification & rôles (RLS) | ✅ schéma livré |
| 3 | Tableau de bord | ✅ démo livrée |
| 4 | Gestion des véhicules | ✅ démo livrée |
| 5 | Gestion des commandes | ⏳ prochaine itération |
| 6 | Planification des tournées (optimisation simulée) | ⏳ |
| 7 | Mode conducteur mobile (trajets) | ⏳ |
| 8 | Carburant & entretien | ⏳ |
| — | Carte / géolocalisation, matériel, incidents, rapports/exports, notifications | ⏳ |

---

## 5. Structure du projet
```
scop-cae-flotte/
├── README.md
├── demo/
│   ├── index.html        # application de démonstration (React + Tailwind)
│   ├── manifest.json     # PWA
│   ├── sw.js             # service worker (hors-ligne)
│   └── icons/            # (à fournir : icon-192.png, icon-512.png)
└── supabase/
    └── migrations/
        ├── 0001_schema.sql
        ├── 0002_rls.sql
        └── 0003_seed.sql
```
