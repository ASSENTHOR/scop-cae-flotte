-- ============================================================================
-- SCOP CAE Flotte — Schéma PostgreSQL / Supabase
-- Migration 0001 : structure de base (tables, enums, index, contraintes)
-- ----------------------------------------------------------------------------
-- Application de gestion de flotte automobile pour entreprise d'électricité.
-- Base : PostgreSQL 15 (Supabase). Auth : Supabase Auth (table auth.users).
-- Sécurité : Row Level Security (voir migration 0002_rls.sql).
-- ============================================================================

create extension if not exists "uuid-ossp";
create extension if not exists "pgcrypto";

-- ============================================================================
-- 1. TYPES ÉNUMÉRÉS
-- ============================================================================

create type user_role as enum (
  'administrateur',       -- accès complet
  'gestionnaire_flotte',  -- véhicules, documents, entretiens, affectations, stats
  'charge_affaires',      -- commandes, chantiers, tournées, livraisons
  'conducteur',           -- missions, trajets, carburant, incidents
  'consultation'          -- lecture seule
);

create type vehicle_status as enum (
  'disponible',
  'reserve',
  'en_mission',
  'en_entretien',
  'immobilise'
);

create type vehicle_ownership as enum (
  'propriete',
  'credit_bail',
  'location'
);

create type driver_status as enum (
  'disponible',
  'indisponible'
);

create type site_status as enum (
  'prevu',
  'en_cours',
  'suspendu',
  'termine'
);

create type order_type as enum (
  'enlevement_fournisseur',
  'livraison_chantier',
  'retour_depot',
  'depannage',
  'autre'
);

create type order_status as enum (
  'brouillon',
  'a_planifier',
  'planifiee',
  'en_cours',
  'livree',
  'annulee',
  'en_retard'
);

create type order_priority as enum (
  'basse',
  'normale',
  'haute',
  'urgente'
);

create type route_status as enum (
  'planifiee',
  'en_cours',
  'terminee',
  'annulee'
);

create type stop_status as enum (
  'a_faire',
  'en_cours',
  'termine',
  'echoue'
);

create type trip_status as enum (
  'en_cours',
  'termine',
  'annule'
);

create type fuel_type as enum (
  'diesel',
  'essence',
  'gnv',
  'electrique',
  'hybride'
);

create type maintenance_type as enum (
  'revision',
  'vidange',
  'pneus',
  'freins',
  'controle_technique',
  'reparation',
  'autre'
);

create type maintenance_status as enum (
  'planifie',
  'en_cours',
  'realise',
  'annule'
);

create type document_type as enum (
  'carte_grise',
  'assurance',
  'controle_technique',
  'contrat',
  'facture',
  'autre'
);

create type equipment_status as enum (
  'bon_etat',
  'use',
  'endommage',
  'manquant'
);

create type incident_type as enum (
  'accident',
  'panne',
  'vol',
  'bris_glace',
  'crevaison',
  'infraction',
  'autre'
);

create type incident_status as enum (
  'declare',
  'en_cours',
  'clos'
);

create type immobilisation_level as enum (
  'aucune',
  'partielle',
  'totale'
);

create type notification_type as enum (
  'mission_affectee',
  'tournee_modifiee',
  'commande_retard',
  'entretien_a_prevoir',
  'document_expire',
  'consommation_anormale',
  'vehicule_immobilise',
  'incident_declare'
);

-- ============================================================================
-- 2. UTILITAIRE : mise à jour automatique de updated_at
-- ============================================================================

create or replace function set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ============================================================================
-- 3. TABLES
-- ============================================================================

-- --- Utilisateurs (profil applicatif lié à auth.users) ----------------------
create table users (
  id            uuid primary key references auth.users(id) on delete cascade,
  email         text not null unique,
  nom           text not null,
  prenom        text not null,
  role          user_role not null default 'consultation',
  telephone     text,
  actif         boolean not null default true,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- --- Conducteurs ------------------------------------------------------------
create table drivers (
  id                uuid primary key default uuid_generate_v4(),
  user_id           uuid references users(id) on delete set null, -- si le conducteur a un compte
  nom               text not null,
  prenom            text not null,
  email             text,
  telephone         text,
  equipe            text,
  fonction          text,
  numero_permis     text,
  permis_validite   date,
  vehicule_habituel uuid,               -- FK ajoutée après création de vehicles
  statut            driver_status not null default 'disponible',
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

-- --- Véhicules --------------------------------------------------------------
create table vehicles (
  id                    uuid primary key default uuid_generate_v4(),
  immatriculation       text not null unique,
  marque                text not null,
  modele                text not null,
  annee                 int,
  motorisation          fuel_type,
  type_vehicule         text,                    -- fourgon, VUL, camion, léger...
  capacite_chargement   numeric(10,2),           -- en kg
  volume_utile          numeric(10,2),           -- en m3
  kilometrage_actuel    int not null default 0,
  conducteur_habituel   uuid references drivers(id) on delete set null,
  statut                vehicle_status not null default 'disponible',
  photo_url             text,
  controle_technique     date,
  assurance_expiration  date,
  prochaine_revision    date,
  type_detention        vehicle_ownership not null default 'propriete',
  km_max_contrat        int,
  cout_mensuel          numeric(10,2),
  carte_carburant       text,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- FK circulaire : véhicule habituel d'un conducteur
alter table drivers
  add constraint drivers_vehicule_habituel_fkey
  foreign key (vehicule_habituel) references vehicles(id) on delete set null;

-- --- Affectations véhicule <-> conducteur (historique) ----------------------
create table vehicle_assignments (
  id           uuid primary key default uuid_generate_v4(),
  vehicle_id   uuid not null references vehicles(id) on delete cascade,
  driver_id    uuid not null references drivers(id) on delete cascade,
  date_debut   timestamptz not null default now(),
  date_fin     timestamptz,
  motif        text,
  created_by   uuid references users(id) on delete set null,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- --- Documents véhicule -----------------------------------------------------
create table vehicle_documents (
  id            uuid primary key default uuid_generate_v4(),
  vehicle_id    uuid not null references vehicles(id) on delete cascade,
  type          document_type not null,
  nom           text not null,
  fichier_url   text,                  -- Supabase Storage
  date_document date,
  date_expiration date,
  created_by    uuid references users(id) on delete set null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- --- Relevés kilométriques --------------------------------------------------
create table odometer_readings (
  id           uuid primary key default uuid_generate_v4(),
  vehicle_id   uuid not null references vehicles(id) on delete cascade,
  driver_id    uuid references drivers(id) on delete set null,
  kilometrage  int not null,
  releve_le    timestamptz not null default now(),
  photo_url    text,
  source       text default 'manuel',  -- manuel, trajet, plein...
  created_at   timestamptz not null default now()
);

-- --- Fournisseurs -----------------------------------------------------------
create table suppliers (
  id            uuid primary key default uuid_generate_v4(),
  nom           text not null,
  adresse       text,
  latitude      double precision,
  longitude     double precision,
  contact       text,
  telephone     text,
  email         text,
  horaires      text,                  -- ex "8h-12h / 14h-18h"
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- --- Chantiers / Affaires ---------------------------------------------------
create table construction_sites (
  id                    uuid primary key default uuid_generate_v4(),
  nom                   text not null,
  numero_affaire        text unique,
  client                text,
  adresse               text,
  latitude              double precision,
  longitude             double precision,
  charge_affaires_id    uuid references users(id) on delete set null,
  chef_chantier         text,
  date_debut            date,
  date_fin              date,
  statut                site_status not null default 'prevu',
  horaires_acces        text,
  contraintes_livraison text,
  contact_sur_place     text,
  telephone             text,
  commentaires          text,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- --- Commandes / Missions ---------------------------------------------------
create table orders (
  id                    uuid primary key default uuid_generate_v4(),
  numero                text not null unique,          -- généré automatiquement
  type                  order_type not null,
  site_id               uuid references construction_sites(id) on delete set null,
  charge_affaires_id    uuid references users(id) on delete set null,
  supplier_id           uuid references suppliers(id) on delete set null,
  adresse_enlevement    text,
  adresse_livraison     text,
  date_souhaitee        date,
  creneau_horaire       text,                          -- ex "8h-10h"
  priorite              order_priority not null default 'normale',
  description_materiel  text,
  quantite              numeric(10,2),
  poids_estime          numeric(10,2),                 -- kg
  volume_estime         numeric(10,2),                 -- m3
  vehicule_requis       text,
  nb_personnes          int default 1,
  temps_estime_min      int,                           -- minutes sur place
  contact               text,
  telephone             text,
  statut                order_status not null default 'brouillon',
  commentaires          text,
  created_by            uuid references users(id) on delete set null,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- Séquence pour la numérotation automatique des commandes
create sequence if not exists orders_numero_seq;

create or replace function generate_order_numero()
returns trigger language plpgsql as $$
begin
  if new.numero is null or new.numero = '' then
    new.numero := 'CMD-' || to_char(now(), 'YYYY') || '-' ||
                  lpad(nextval('orders_numero_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create trigger trg_orders_numero
  before insert on orders
  for each row execute function generate_order_numero();

-- --- Tournées ---------------------------------------------------------------
create table routes (
  id                    uuid primary key default uuid_generate_v4(),
  date_tournee          date not null,
  vehicle_id            uuid references vehicles(id) on delete set null,
  driver_id             uuid references drivers(id) on delete set null,
  statut                route_status not null default 'planifiee',
  heure_depart          timestamptz,
  heure_arrivee_estimee timestamptz,
  distance_totale_km    numeric(10,2),
  duree_totale_min      int,
  cout_estime           numeric(10,2),
  km_economises         numeric(10,2) default 0,       -- gain vs trajets séparés
  point_depart          text,
  point_arrivee         text,
  optimisee             boolean not null default false,
  created_by            uuid references users(id) on delete set null,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- --- Arrêts d'une tournée (ordre optimisé) ----------------------------------
create table route_stops (
  id                 uuid primary key default uuid_generate_v4(),
  route_id           uuid not null references routes(id) on delete cascade,
  order_id           uuid references orders(id) on delete set null,
  ordre              int not null,                     -- position dans la tournée
  adresse            text,
  latitude           double precision,
  longitude          double precision,
  heure_prevue       timestamptz,
  duree_sur_place_min int,
  statut             stop_status not null default 'a_faire',
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  unique (route_id, ordre)
);

-- --- Trajets ----------------------------------------------------------------
create table trips (
  id                 uuid primary key default uuid_generate_v4(),
  vehicle_id         uuid not null references vehicles(id) on delete cascade,
  driver_id          uuid references drivers(id) on delete set null,
  route_id           uuid references routes(id) on delete set null,
  site_id            uuid references construction_sites(id) on delete set null,
  depart_at          timestamptz,
  arrivee_at         timestamptz,
  adresse_depart     text,
  adresse_arrivee    text,
  km_depart          int,
  km_arrivee         int,
  distance_calculee  numeric(10,2),
  distance_gps       numeric(10,2),
  motif              text,
  peages             numeric(10,2) default 0,
  stationnement      numeric(10,2) default 0,
  photo_compteur_depart_url  text,
  photo_compteur_arrivee_url text,
  latitude_depart    double precision,
  longitude_depart   double precision,
  statut             trip_status not null default 'en_cours',
  commentaires       text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- Lien N-N entre trajets et commandes
create table trip_orders (
  trip_id    uuid not null references trips(id) on delete cascade,
  order_id   uuid not null references orders(id) on delete cascade,
  primary key (trip_id, order_id)
);

-- --- Pleins de carburant ----------------------------------------------------
create table fuel_entries (
  id                 uuid primary key default uuid_generate_v4(),
  vehicle_id         uuid not null references vehicles(id) on delete cascade,
  driver_id          uuid references drivers(id) on delete set null,
  date_plein         timestamptz not null default now(),
  kilometrage        int,
  litres             numeric(8,2) not null,
  montant_ttc        numeric(10,2) not null,
  prix_litre         numeric(6,3) generated always as (
                       case when litres > 0 then round(montant_ttc / litres, 3) else null end
                     ) stored,
  station            text,
  type_carburant     fuel_type,
  carte_carburant    text,
  photo_ticket_url   text,
  consommation_100km numeric(6,2),   -- calculée applicativement vs plein précédent
  cout_km            numeric(6,3),
  anomalie           boolean not null default false,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- --- Opérations d'entretien -------------------------------------------------
create table maintenance_operations (
  id                 uuid primary key default uuid_generate_v4(),
  vehicle_id         uuid not null references vehicles(id) on delete cascade,
  type               maintenance_type not null,
  statut             maintenance_status not null default 'planifie',
  description        text,
  date_prevue        date,
  date_realisee      date,
  kilometrage_prevu  int,
  kilometrage_realise int,
  cout               numeric(10,2),
  garage             text,
  facture_url        text,
  alerte_km          int,               -- déclenche alerte à ce km
  alerte_date        date,              -- déclenche alerte à cette date
  created_by         uuid references users(id) on delete set null,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- --- Matériel embarqué ------------------------------------------------------
create table vehicle_equipment (
  id                 uuid primary key default uuid_generate_v4(),
  vehicle_id         uuid references vehicles(id) on delete set null,
  nom                text not null,
  categorie          text,             -- outillage, EPI, mesure, échelle, consommable...
  numero_inventaire  text unique,
  qr_code            text,
  photo_url          text,
  etat               equipment_status not null default 'bon_etat',
  date_affectation   date,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- Historique des transferts de matériel
create table equipment_transfers (
  id                 uuid primary key default uuid_generate_v4(),
  equipment_id       uuid not null references vehicle_equipment(id) on delete cascade,
  from_vehicle_id    uuid references vehicles(id) on delete set null,
  to_vehicle_id      uuid references vehicles(id) on delete set null,
  transfere_le       timestamptz not null default now(),
  motif              text,
  created_by         uuid references users(id) on delete set null
);

-- --- Positions véhicules (géolocalisation) ----------------------------------
create table vehicle_positions (
  id           uuid primary key default uuid_generate_v4(),
  vehicle_id   uuid not null references vehicles(id) on delete cascade,
  driver_id    uuid references drivers(id) on delete set null,
  latitude     double precision not null,
  longitude    double precision not null,
  vitesse      numeric(6,2),
  cap          numeric(6,2),
  source       text default 'telephone',   -- telephone, boitier_gps
  destination  text,
  eta          timestamptz,
  releve_le    timestamptz not null default now()
);

-- --- Incidents --------------------------------------------------------------
create table incidents (
  id                 uuid primary key default uuid_generate_v4(),
  vehicle_id         uuid references vehicles(id) on delete set null,
  driver_id          uuid references drivers(id) on delete set null,
  date_incident      timestamptz not null default now(),
  latitude           double precision,
  longitude          double precision,
  lieu               text,
  type               incident_type not null,
  description        text,
  tiers_impliques    text,
  temoins            text,
  niveau_immobilisation immobilisation_level not null default 'aucune',
  statut             incident_status not null default 'declare',
  cout_estime        numeric(10,2),
  cout_reel          numeric(10,2),
  photos             text[],            -- URLs Supabase Storage
  documents          text[],
  created_by         uuid references users(id) on delete set null,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- --- Notifications ----------------------------------------------------------
create table notifications (
  id           uuid primary key default uuid_generate_v4(),
  user_id      uuid references users(id) on delete cascade,
  type         notification_type not null,
  titre        text not null,
  message      text,
  lien         text,                  -- route applicative concernée
  lu           boolean not null default false,
  created_at   timestamptz not null default now()
);

-- --- Journal d'audit --------------------------------------------------------
create table audit_logs (
  id           uuid primary key default uuid_generate_v4(),
  user_id      uuid references users(id) on delete set null,
  action       text not null,         -- insert, update, delete
  table_name   text not null,
  record_id    uuid,
  anciennes_valeurs jsonb,
  nouvelles_valeurs jsonb,
  created_at   timestamptz not null default now()
);

-- ============================================================================
-- 4. INDEX
-- ============================================================================

create index idx_drivers_statut          on drivers(statut);
create index idx_vehicles_statut         on vehicles(statut);
create index idx_vehicles_conducteur     on vehicles(conducteur_habituel);
create index idx_assignments_vehicle     on vehicle_assignments(vehicle_id);
create index idx_assignments_driver      on vehicle_assignments(driver_id);
create index idx_documents_vehicle       on vehicle_documents(vehicle_id);
create index idx_documents_expiration    on vehicle_documents(date_expiration);
create index idx_odometer_vehicle        on odometer_readings(vehicle_id, releve_le desc);
create index idx_orders_statut           on orders(statut);
create index idx_orders_site             on orders(site_id);
create index idx_orders_date             on orders(date_souhaitee);
create index idx_orders_charge           on orders(charge_affaires_id);
create index idx_routes_date             on routes(date_tournee);
create index idx_routes_vehicle          on routes(vehicle_id);
create index idx_route_stops_route       on route_stops(route_id, ordre);
create index idx_trips_vehicle           on trips(vehicle_id, depart_at desc);
create index idx_trips_driver            on trips(driver_id);
create index idx_trips_statut            on trips(statut);
create index idx_fuel_vehicle            on fuel_entries(vehicle_id, date_plein desc);
create index idx_maintenance_vehicle     on maintenance_operations(vehicle_id);
create index idx_maintenance_date        on maintenance_operations(date_prevue);
create index idx_equipment_vehicle       on vehicle_equipment(vehicle_id);
create index idx_positions_vehicle       on vehicle_positions(vehicle_id, releve_le desc);
create index idx_incidents_vehicle       on incidents(vehicle_id);
create index idx_incidents_statut        on incidents(statut);
create index idx_notifications_user      on notifications(user_id, lu);
create index idx_audit_table             on audit_logs(table_name, record_id);

-- ============================================================================
-- 5. TRIGGERS updated_at
-- ============================================================================

do $$
declare t text;
begin
  foreach t in array array[
    'users','drivers','vehicles','vehicle_assignments','vehicle_documents',
    'suppliers','construction_sites','orders','routes','route_stops','trips',
    'fuel_entries','maintenance_operations','vehicle_equipment','incidents'
  ]
  loop
    execute format(
      'create trigger trg_%s_updated_at before update on %I
       for each row execute function set_updated_at();', t, t);
  end loop;
end $$;

-- ============================================================================
-- Fin de la migration 0001
-- ============================================================================
