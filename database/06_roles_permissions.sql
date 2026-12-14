-- =====================================================================
-- 06  ROLES  (least privilege)
--
-- Group roles (NOLOGIN) hold the privileges. Login roles (what the PHP app
-- really connects as) just inherit from one group role.
--
--   gym_login_role  -> login page only      (login user: gym_login_user)
--   gym_kiosk_role  -> check-in kiosk only  (login user: gym_kiosk_user)
--   gym_staff_role  -> front-desk staff     (login user: gym_staff_user)
--   gym_admin_role  -> admin (= staff + staff/plan management) (gym_admin_user)
--
-- The GRANTs themselves are in 18_grants.sql, because they can only be
-- written after every table, function and procedure exists.
-- Change the passwords below before using the system for real.
-- =====================================================================

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_login_role') THEN
        CREATE ROLE gym_login_role NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_kiosk_role') THEN
        CREATE ROLE gym_kiosk_role NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_staff_role') THEN
        CREATE ROLE gym_staff_role NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_admin_role') THEN
        CREATE ROLE gym_admin_role NOLOGIN;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_login_user') THEN
        CREATE ROLE gym_login_user LOGIN PASSWORD 'gym_login_pass'
            NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_kiosk_user') THEN
        CREATE ROLE gym_kiosk_user LOGIN PASSWORD 'gym_kiosk_pass'
            NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_staff_user') THEN
        CREATE ROLE gym_staff_user LOGIN PASSWORD 'gym_staff_pass'
            NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_admin_user') THEN
        CREATE ROLE gym_admin_user LOGIN PASSWORD 'gym_admin_user_pass'
            NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
END
$$;

-- The old single-purpose login from the first version is no longer used
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gym_app_user') THEN
        REVOKE gym_staff_role FROM gym_app_user;
        ALTER ROLE gym_app_user NOLOGIN;
    END IF;
END
$$;

GRANT gym_login_role TO gym_login_user;
GRANT gym_kiosk_role TO gym_kiosk_user;
GRANT gym_staff_role TO gym_staff_user;
GRANT gym_admin_role TO gym_admin_user;
GRANT gym_staff_role TO gym_admin_role;      -- an admin can do everything staff can

-- Nobody gets anything by default
REVOKE ALL ON DATABASE gym_db FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE gym_db
    TO gym_login_role, gym_kiosk_role, gym_staff_role, gym_admin_role;
GRANT USAGE ON SCHEMA public
    TO gym_login_role, gym_kiosk_role, gym_staff_role, gym_admin_role;

-- PostgreSQL gives EVERY role EXECUTE on new functions by default. Turn that off,
-- so a function or procedure added later is private until it is granted on purpose.
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
