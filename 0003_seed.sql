-- ============================================================================
-- SCOP CAE Flotte — Migration 0003 : données de démonstration
-- ----------------------------------------------------------------------------
-- Jeu de données réaliste pour une entreprise d'électricité (BTP).
-- NB : les utilisateurs applicatifs doivent d'abord exister dans auth.users.
--      Ici on crée les conducteurs sans compte (user_id NULL) pour la démo.
-- ============================================================================

-- --- Conducteurs -------------------------------------------------------------
insert into drivers (id, nom, prenom, email, telephone, equipe, fonction, numero_permis, permis_validite, statut) values
  ('11111111-1111-1111-1111-111111111101','Martin','Julien','j.martin@scopcae.fr','0611000101','Équipe A','Électricien','B-123456','2028-05-30','disponible'),
  ('11111111-1111-1111-1111-111111111102','Bernard','Sophie','s.bernard@scopcae.fr','0611000102','Équipe A','Chef d''équipe','B-223456','2027-11-15','disponible'),
  ('11111111-1111-1111-1111-111111111103','Petit','Karim','k.petit@scopcae.fr','0611000103','Équipe B','Électricien','B-323456','2026-09-01','indisponible'),
  ('11111111-1111-1111-1111-111111111104','Durand','Marie','m.durand@scopcae.fr','0611000104','Équipe B','Monteur','B-423456','2029-02-20','disponible'),
  ('11111111-1111-1111-1111-111111111105','Moreau','Thomas','t.moreau@scopcae.fr','0611000105','Logistique','Chauffeur-livreur','C-523456','2027-06-10','disponible');

-- --- Véhicules ---------------------------------------------------------------
insert into vehicles (id, immatriculation, marque, modele, annee, motorisation, type_vehicule, capacite_chargement, volume_utile, kilometrage_actuel, conducteur_habituel, statut, controle_technique, assurance_expiration, prochaine_revision, type_detention, km_max_contrat, cout_mensuel, carte_carburant) values
  ('22222222-2222-2222-2222-222222222201','EF-123-AB','Renault','Master L3H2',2022,'diesel','Fourgon',1400,13.0,68450,'11111111-1111-1111-1111-111111111101','en_mission','2026-11-20','2026-12-31','2026-09-15','credit_bail',150000,489.00,'TOTAL-0012'),
  ('22222222-2222-2222-2222-222222222202','EF-456-CD','Peugeot','Expert',2021,'diesel','Fourgonnette',1000,6.6,94210,'11111111-1111-1111-1111-111111111102','disponible','2026-08-05','2027-01-10','2026-08-01','location',120000,389.00,'TOTAL-0013'),
  ('22222222-2222-2222-2222-222222222203','EF-789-EF','Citroën','Jumper',2020,'diesel','Fourgon',1500,15.0,131980,'11111111-1111-1111-1111-111111111103','en_entretien','2026-07-30','2026-10-01','2026-07-25','propriete',null,0,'TOTAL-0014'),
  ('22222222-2222-2222-2222-222222222204','EF-012-GH','Renault','Kangoo',2023,'electrique','VUL léger',650,3.9,21340,'11111111-1111-1111-1111-111111111104','disponible','2027-03-12','2027-02-28','2026-11-01','credit_bail',100000,349.00,'ELEC-0001'),
  ('22222222-2222-2222-2222-222222222205','EF-345-IJ','Iveco','Daily',2019,'diesel','Camion léger',2800,19.6,178500,'11111111-1111-1111-1111-111111111105','immobilise','2026-08-18','2026-12-05','2026-08-10','propriete',null,0,'TOTAL-0015'),
  ('22222222-2222-2222-2222-222222222206','EF-678-KL','Volkswagen','Transporter',2022,'diesel','Fourgonnette',1200,9.3,55600,null,'reserve','2027-01-25','2027-03-15','2026-12-20','location',130000,415.00,'TOTAL-0016');

-- --- Fournisseurs ------------------------------------------------------------
insert into suppliers (id, nom, adresse, latitude, longitude, contact, telephone, horaires) values
  ('33333333-3333-3333-3333-333333333301','Rexel Distribution','12 rue de l''Industrie, 69100 Villeurbanne',45.7700,4.8800,'Accueil pro','0472000001','7h30-12h / 13h30-18h'),
  ('33333333-3333-3333-3333-333333333302','Sonepar','45 av. des Frères Lumière, 69008 Lyon',45.7360,4.8710,'Comptoir','0472000002','8h-12h / 14h-18h'),
  ('33333333-3333-3333-3333-333333333303','CGED','8 chemin du Génie, 69120 Vaulx-en-Velin',45.7770,4.9200,'Service pro','0472000003','7h-17h');

-- --- Chantiers ---------------------------------------------------------------
insert into construction_sites (id, nom, numero_affaire, client, adresse, latitude, longitude, chef_chantier, date_debut, date_fin, statut, horaires_acces, contraintes_livraison, contact_sur_place, telephone) values
  ('44444444-4444-4444-4444-444444444401','Rénovation Écoles Bron','AFF-2026-014','Ville de Bron','Groupe scolaire Jean Moulin, 69500 Bron',45.7350,4.9100,'S. Bernard','2026-06-01','2026-09-30','en_cours','7h-17h hors récréation','Accès livraison par l''arrière','Gardien','0478000014'),
  ('44444444-4444-4444-4444-444444444402','Immeuble Résidentiel Part-Dieu','AFF-2026-021','Bouygues Immobilier','Tour B, 69003 Lyon',45.7600,4.8570,'K. Petit','2026-05-15','2026-12-15','en_cours','8h-18h','Nacelle obligatoire étages','Conducteur travaux','0478000021'),
  ('44444444-4444-4444-4444-444444444403','Zone Commerciale Saint-Priest','AFF-2026-030','Groupe Casino','ZAC des Perches, 69800 Saint-Priest',45.7000,4.9400,'M. Durand','2026-07-10','2026-11-20','prevu','6h-20h','Livraison quai numéroté','Responsable site','0478000030');

-- --- Commandes / Missions ----------------------------------------------------
insert into orders (id, numero, type, site_id, supplier_id, adresse_enlevement, adresse_livraison, date_souhaitee, creneau_horaire, priorite, description_materiel, quantite, poids_estime, volume_estime, vehicule_requis, nb_personnes, temps_estime_min, statut) values
  ('55555555-5555-5555-5555-555555555501','CMD-2026-00001','enlevement_fournisseur','44444444-4444-4444-4444-444444444401','33333333-3333-3333-3333-333333333301','12 rue de l''Industrie, Villeurbanne','Groupe scolaire Jean Moulin, Bron','2026-07-25','8h-10h','haute','Câbles U1000 R2V + chemins de câbles',30,420,2.5,'Fourgon',1,30,'a_planifier'),
  ('55555555-5555-5555-5555-555555555502','CMD-2026-00002','livraison_chantier','44444444-4444-4444-4444-444444444402',null,'Dépôt SCOP CAE','Tour B, Part-Dieu, Lyon','2026-07-25','10h-12h','urgente','Tableaux électriques préfabriqués',4,320,3.0,'Fourgon',2,45,'a_planifier'),
  ('55555555-5555-5555-5555-555555555503','CMD-2026-00003','depannage',null,null,null,'15 rue Garibaldi, 69006 Lyon','2026-07-24','ASAP','urgente','Intervention coupure tableau divisionnaire',1,20,0.2,'VUL léger',1,90,'en_cours'),
  ('55555555-5555-5555-5555-555555555504','CMD-2026-00004','enlevement_fournisseur','44444444-4444-4444-4444-444444444403','33333333-3333-3333-3333-333333333302','45 av. des Frères Lumière, Lyon','ZAC des Perches, Saint-Priest','2026-07-26','14h-16h','normale','Luminaires LED + appareillage',60,180,1.8,'Fourgonnette',1,25,'planifiee'),
  ('55555555-5555-5555-5555-555555555505','CMD-2026-00005','retour_depot','44444444-4444-4444-4444-444444444401',null,'Groupe scolaire Jean Moulin, Bron','Dépôt SCOP CAE','2026-07-23','16h-17h','basse','Retour touret câble + chutes',1,150,1.0,'Fourgon',1,20,'en_retard');

-- --- Pleins de carburant -----------------------------------------------------
insert into fuel_entries (vehicle_id, driver_id, date_plein, kilometrage, litres, montant_ttc, station, type_carburant, carte_carburant, consommation_100km, cout_km) values
  ('22222222-2222-2222-2222-222222222201','11111111-1111-1111-1111-111111111101','2026-07-20 08:15',68010,62.4,109.20,'TotalEnergies Bron','diesel','TOTAL-0012',9.8,0.171),
  ('22222222-2222-2222-2222-222222222202','11111111-1111-1111-1111-111111111102','2026-07-18 17:40',93850,48.1,84.18,'TotalEnergies Lyon 8','diesel','TOTAL-0013',7.9,0.138),
  ('22222222-2222-2222-2222-222222222205','11111111-1111-1111-1111-111111111105','2026-07-15 12:05',178100,71.0,127.80,'Avia Saint-Priest','diesel','TOTAL-0015',14.6,0.256);

-- --- Entretiens --------------------------------------------------------------
insert into maintenance_operations (vehicle_id, type, statut, description, date_prevue, kilometrage_prevu, cout, garage, alerte_km, alerte_date) values
  ('22222222-2222-2222-2222-222222222203','revision','en_cours','Révision 130 000 km + distribution','2026-07-25',132000,890.00,'Garage Central Lyon',132000,'2026-07-25'),
  ('22222222-2222-2222-2222-222222222201','controle_technique','planifie','Contrôle technique périodique','2026-11-20',null,85.00,'Autosur Bron',null,'2026-11-20'),
  ('22222222-2222-2222-2222-222222222202','vidange','planifie','Vidange + filtres','2026-08-01',95000,180.00,'Garage Central Lyon',95000,'2026-08-01'),
  ('22222222-2222-2222-2222-222222222205','reparation','planifie','Embrayage à remplacer (immobilisé)','2026-07-28',null,1450.00,'Garage Poids Lourds Est',null,'2026-07-28');

-- --- Matériel embarqué -------------------------------------------------------
insert into vehicle_equipment (vehicle_id, nom, categorie, numero_inventaire, etat, date_affectation) values
  ('22222222-2222-2222-2222-222222222201','Perforateur SDS-Max','outillage','INV-0001','bon_etat','2026-01-10'),
  ('22222222-2222-2222-2222-222222222201','Échelle télescopique 4m','echelle','INV-0002','use','2026-01-10'),
  ('22222222-2222-2222-2222-222222222204','Multimètre Fluke 179','mesure','INV-0003','bon_etat','2026-03-05'),
  ('22222222-2222-2222-2222-222222222202','Lot EPI (casque, gants, harnais)','epi','INV-0004','bon_etat','2026-02-01'),
  ('22222222-2222-2222-2222-222222222205','Groupe électrogène 3kVA','outillage','INV-0005','endommage','2026-04-12');

-- --- Positions véhicules (dernières connues) --------------------------------
insert into vehicle_positions (vehicle_id, driver_id, latitude, longitude, vitesse, source, destination, eta, releve_le) values
  ('22222222-2222-2222-2222-222222222201','11111111-1111-1111-1111-111111111101',45.7350,4.9100,0,'telephone','Chantier Bron','2026-07-24 09:30','2026-07-24 09:12'),
  ('22222222-2222-2222-2222-222222222204','11111111-1111-1111-1111-111111111104',45.7600,4.8570,42,'telephone','Part-Dieu','2026-07-24 09:25','2026-07-24 09:14');

-- --- Incidents ---------------------------------------------------------------
insert into incidents (vehicle_id, driver_id, date_incident, lieu, type, description, niveau_immobilisation, statut, cout_estime) values
  ('22222222-2222-2222-2222-222222222205','11111111-1111-1111-1111-111111111105','2026-07-14 10:20','ZAC Saint-Priest','panne','Embrayage HS, véhicule immobilisé sur site','totale','en_cours',1450.00),
  ('22222222-2222-2222-2222-222222222202','11111111-1111-1111-1111-111111111102','2026-06-28 15:00','Parking chantier Bron','bris_glace','Pare-brise fissuré par gravillon','aucune','clos',280.00);

-- ============================================================================
-- Fin de la migration 0003
-- ============================================================================
