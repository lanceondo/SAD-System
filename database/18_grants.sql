-- =====================================================================
-- 18  GRANT / REVOKE  (runs last, after every object exists)
--
--  * Nobody can INSERT / UPDATE / DELETE any table directly.
--    All writing goes through stored procedures, which run as their
--    owner (SECURITY DEFINER) and check their inputs themselves.
--  * Roles can only SELECT what their pages show.
--  * The password columns of admin / staff are not readable by anyone
--    except fn_authenticate().
-- =====================================================================

-- ---- 1. start from zero (also undoes the default EXECUTE-for-everyone) ----
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM PUBLIC, gym_login_role, gym_kiosk_role, gym_staff_role, gym_admin_role;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, gym_login_role, gym_kiosk_role, gym_staff_role, gym_admin_role;
REVOKE ALL ON ALL ROUTINES  IN SCHEMA public FROM PUBLIC, gym_login_role, gym_kiosk_role, gym_staff_role, gym_admin_role;

-- ---- 2. procedures that write run with their owner's rights ----
-- (search_path is pinned so nobody can hijack them with a look-alike object)
ALTER PROCEDURE sp_create_member     SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_update_member     SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_delete_member     SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_archive_member    SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_restore_member    SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_record_payment    SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_check_in          SECURITY DEFINER SET search_path = public, pg_temp;
ALTER PROCEDURE sp_check_out         SECURITY DEFINER SET search_path = public, pg_temp;
ALTER FUNCTION  fn_close_stale_attendance SECURITY DEFINER SET search_path = public, pg_temp;

-- ---- 3. LOGIN page ----
GRANT EXECUTE ON FUNCTION  fn_authenticate    TO gym_login_role;
GRANT EXECUTE ON PROCEDURE sp_upgrade_password TO gym_login_role;
GRANT EXECUTE ON PROCEDURE sp_log_login        TO gym_login_role;

-- ---- 4. KIOSK ----
GRANT EXECUTE ON PROCEDURE sp_check_in  TO gym_kiosk_role;
GRANT EXECUTE ON PROCEDURE sp_check_out TO gym_kiosk_role;
GRANT EXECUTE ON FUNCTION  fn_kiosk_find_members TO gym_kiosk_role;
GRANT EXECUTE ON FUNCTION  fn_kiosk_member_info  TO gym_kiosk_role;
GRANT EXECUTE ON FUNCTION  fn_kiosk_welcome      TO gym_kiosk_role;

-- ---- 5. STAFF (read-only on tables, write through procedures) ----
GRANT SELECT ON member, membership, membership_plan, payment, attendance TO gym_staff_role;
GRANT SELECT (staff_id, first_name, last_name, account_status) ON staff TO gym_staff_role;  -- no email / username / password

GRANT EXECUTE ON FUNCTION fn_get_plans, fn_get_members, fn_get_member_list,
                          fn_get_archived_members, fn_search_members,
                          fn_search_archived_members, fn_count_members,
                          fn_close_stale_attendance, fn_search_attendance, fn_count_attendance
      TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_create_member, sp_update_member, sp_archive_member,
                           sp_restore_member, sp_record_payment, sp_log_logout
      TO gym_staff_role;

-- ---- 6. ADMIN (everything staff can do, plus) ----
GRANT SELECT ON activity_log TO gym_admin_role;
GRANT SELECT (username) ON staff TO gym_admin_role;                   -- admin also sees usernames (still no password)

GRANT EXECUTE ON PROCEDURE sp_delete_member, sp_create_staff, sp_set_staff_status,
                           sp_reset_staff_password, sp_update_plan_price
      TO gym_admin_role;
-- fn_assert_active_staff is only called from inside the procedures above,
-- which run as their owner, so no role needs EXECUTE on it.
