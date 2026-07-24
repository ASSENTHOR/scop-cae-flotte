-- ============================================================================
-- SCOP CAE Flotte — Migration 0002 : Row Level Security & audit
-- ----------------------------------------------------------------------------
-- Gestion des droits par rôle applicatif (colonne users.role).
-- Principe :
--   * administrateur / gestionnaire_flotte : accès complet lecture/écriture.
--   * charge_affaires : gère commandes, chantiers, tournées ; lecture du reste.
--   * conducteur : lecture globale limitée + écriture sur SES trajets, pleins,
--     relevés km, incidents, positions.
--   * consultation : lecture seule.
-- ============================================================================

-- --- Fonctions utilitaires (SECURITY DEFINER pour éviter la récursion RLS) ---

create or replace function auth_role()
returns user_role language sql stable security definer set search_path = public as $$
  select role from users where id = auth.uid();
$$;

create or replace function is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select role in ('administrateur','gestionnaire_flotte')
                   from users where id = auth.uid()), false);
$$;

create or replace function can_write()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select role <> 'consultation'
                   from users where id = auth.uid()), false);
$$;

-- Renvoie l'id du conducteur (drivers) associé à l'utilisateur courant
create or replace function current_driver_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from drivers where user_id = auth.uid();
$$;

-- --- Activation RLS sur toutes les tables ------------------------------------

do $$
declare t text;
begin
  foreach t in array array[
    'users','drivers','vehicles','vehicle_assignments','vehicle_documents',
    'odometer_readings','suppliers','construction_sites','orders','routes',
    'route_stops','trips','trip_orders','fuel_entries','maintenance_operations',
    'vehicle_equipment','equipment_transfers','vehicle_positions','incidents',
    'notifications','audit_logs'
  ]
  loop
    execute format('alter table %I enable row level security;', t);
  end loop;
end $$;

-- --- USERS -------------------------------------------------------------------
create policy users_select on users for select using (true);
create policy users_self_update on users for update
  using (id = auth.uid() or is_admin());
create policy users_admin_all on users for all
  using (auth_role() = 'administrateur') with check (auth_role() = 'administrateur');

-- --- Tables « référentiel » : lecture pour tous, écriture gestionnaires ------
-- (vehicles, drivers, suppliers, construction_sites, vehicle_documents,
--  vehicle_assignments, maintenance_operations, vehicle_equipment)

do $$
declare t text;
begin
  foreach t in array array[
    'vehicles','drivers','suppliers','construction_sites','vehicle_documents',
    'vehicle_assignments','maintenance_operations','vehicle_equipment',
    'equipment_transfers','odometer_readings'
  ]
  loop
    execute format('create policy %1$s_select on %1$I for select using (true);', t);
    execute format('create policy %1$s_write on %1$I for all using (is_admin()) with check (is_admin());', t);
  end loop;
end $$;

-- --- COMMANDES & CHANTIERS : chargé d'affaires + gestionnaires ---------------
create policy orders_select on orders for select using (true);
create policy orders_write on orders for all
  using (is_admin() or auth_role() = 'charge_affaires')
  with check (is_admin() or auth_role() = 'charge_affaires');

create policy sites_write on construction_sites for all
  using (is_admin() or auth_role() = 'charge_affaires')
  with check (is_admin() or auth_role() = 'charge_affaires');

-- --- TOURNÉES : gestionnaires + chargé d'affaires ---------------------------
create policy routes_select on routes for select using (true);
create policy routes_write on routes for all
  using (is_admin() or auth_role() = 'charge_affaires')
  with check (is_admin() or auth_role() = 'charge_affaires');

create policy route_stops_select on route_stops for select using (true);
create policy route_stops_write on route_stops for all
  using (is_admin() or auth_role() = 'charge_affaires')
  with check (is_admin() or auth_role() = 'charge_affaires');

-- --- TRAJETS : conducteur écrit les siens -----------------------------------
create policy trips_select on trips for select using (true);
create policy trips_driver_write on trips for all
  using (is_admin() or driver_id = current_driver_id())
  with check (is_admin() or driver_id = current_driver_id());

create policy trip_orders_select on trip_orders for select using (true);
create policy trip_orders_write on trip_orders for all
  using (can_write()) with check (can_write());

-- --- CARBURANT : conducteur saisit les siens --------------------------------
create policy fuel_select on fuel_entries for select using (true);
create policy fuel_driver_write on fuel_entries for all
  using (is_admin() or driver_id = current_driver_id())
  with check (is_admin() or driver_id = current_driver_id());

-- --- POSITIONS : accès restreint (données sensibles) ------------------------
-- Lecture réservée aux gestionnaires/admin + le conducteur concerné.
create policy positions_select on vehicle_positions for select
  using (is_admin() or auth_role() = 'charge_affaires' or driver_id = current_driver_id());
create policy positions_insert on vehicle_positions for insert
  with check (can_write());

-- --- INCIDENTS : conducteur déclare, gestionnaires gèrent -------------------
create policy incidents_select on incidents for select using (true);
create policy incidents_driver_write on incidents for all
  using (is_admin() or driver_id = current_driver_id())
  with check (can_write());

-- --- NOTIFICATIONS : chaque utilisateur voit les siennes --------------------
create policy notifications_select on notifications for select
  using (user_id = auth.uid() or is_admin());
create policy notifications_update on notifications for update
  using (user_id = auth.uid());
create policy notifications_insert on notifications for insert with check (true);

-- --- AUDIT : lecture admin uniquement ---------------------------------------
create policy audit_select on audit_logs for select using (is_admin());
create policy audit_insert on audit_logs for insert with check (true);

-- ============================================================================
-- Trigger générique de journalisation d'audit
-- ============================================================================

create or replace function log_audit()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into audit_logs(user_id, action, table_name, record_id,
                         anciennes_valeurs, nouvelles_valeurs)
  values (
    auth.uid(),
    lower(tg_op),
    tg_table_name,
    coalesce(new.id, old.id),
    case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) else null end,
    case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) else null end
  );
  return coalesce(new, old);
end;
$$;

do $$
declare t text;
begin
  foreach t in array array[
    'vehicles','drivers','orders','routes','trips','maintenance_operations',
    'incidents','construction_sites'
  ]
  loop
    execute format(
      'create trigger trg_%s_audit after insert or update or delete on %I
       for each row execute function log_audit();', t, t);
  end loop;
end $$;

-- ============================================================================
-- Fin de la migration 0002
-- ============================================================================
