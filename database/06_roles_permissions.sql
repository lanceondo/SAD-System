DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_staff_role') THEN
        CREATE ROLE gym_staff_role NOLOGIN;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_app_user') THEN
        CREATE ROLE gym_app_user LOGIN PASSWORD 'gym_app_pass';
    END IF;
END
$$;

REVOKE ALL ON DATABASE gym_db FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL PROCEDURES IN SCHEMA public FROM PUBLIC;

GRANT CONNECT ON DATABASE gym_db TO gym_staff_role;
GRANT USAGE ON SCHEMA public TO gym_staff_role;

REVOKE INSERT, UPDATE, DELETE ON admin, staff, membership_plan, member, membership, payment, attendance FROM gym_staff_role;
GRANT SELECT ON admin, staff, membership_plan, member, membership, payment, attendance, activity_log TO gym_staff_role;
GRANT UPDATE (password) ON admin, staff TO gym_staff_role;

GRANT INSERT ON activity_log TO gym_staff_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO gym_staff_role;

GRANT EXECUTE ON FUNCTION fn_assert_active_staff(INT) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_plans() TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_members(VARCHAR) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_member_list(VARCHAR) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_memberships(VARCHAR) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_payments(INT) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_dashboard_stats() TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_trashed_members() TO gym_staff_role;

GRANT EXECUTE ON PROCEDURE sp_create_member(INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_update_member(INT, INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_delete_member(INT, INT) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_create_membership(INT, INT, INT, DATE) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_update_membership_status(INT, INT, VARCHAR) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_record_payment(INT, INT, NUMERIC, VARCHAR, VARCHAR, VARCHAR) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_log_attendance(INT, INT) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_restore_member(INT, INT) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_purge_expired_trash() TO gym_staff_role;

ALTER PROCEDURE sp_create_member(INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT) SECURITY DEFINER;
ALTER PROCEDURE sp_update_member(INT, INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT) SECURITY DEFINER;
ALTER PROCEDURE sp_delete_member(INT, INT) OWNER TO postgres;
ALTER PROCEDURE sp_delete_member(INT, INT) SECURITY DEFINER;
ALTER PROCEDURE sp_create_membership(INT, INT, INT, DATE) SECURITY DEFINER;
ALTER PROCEDURE sp_update_membership_status(INT, INT, VARCHAR) SECURITY DEFINER;
ALTER PROCEDURE sp_record_payment(INT, INT, NUMERIC, VARCHAR, VARCHAR, VARCHAR) SECURITY DEFINER;
ALTER PROCEDURE sp_log_attendance(INT, INT) SECURITY DEFINER;
ALTER PROCEDURE sp_restore_member(INT, INT) OWNER TO postgres;
ALTER PROCEDURE sp_restore_member(INT, INT) SECURITY DEFINER;
ALTER PROCEDURE sp_purge_expired_trash() OWNER TO postgres;
ALTER PROCEDURE sp_purge_expired_trash() SECURITY DEFINER;

GRANT gym_staff_role TO gym_app_user;