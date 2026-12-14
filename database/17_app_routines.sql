-- =====================================================================
-- 17  Functions / procedures the app needs so it never touches tables
--     directly: login, staff management, plan prices, kiosk lookups.
-- =====================================================================

-- ---------- LOGIN ----------------------------------------------------
-- Looks the account up in admin, then staff. Returns the password hash so
-- PHP can run password_verify(). Only gym_login_role may execute this.
CREATE OR REPLACE FUNCTION fn_authenticate(p_username VARCHAR)
RETURNS TABLE (acct_id INT, acct_role TEXT, acct_first_name VARCHAR,
               acct_last_name VARCHAR, acct_password VARCHAR)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT admin_id, 'admin'::TEXT, first_name, last_name, password
    FROM admin
    WHERE LOWER(username) = LOWER(TRIM(p_username)) AND account_status = 'Active'
    UNION ALL
    SELECT staff_id, 'staff'::TEXT, first_name, last_name, password
    FROM staff
    WHERE LOWER(username) = LOWER(TRIM(p_username)) AND account_status = 'Active'
    LIMIT 1;
$$;

-- Old plain-text passwords are replaced by a hash on first login.
-- It refuses to touch a password that is already hashed.
CREATE OR REPLACE PROCEDURE sp_upgrade_password(p_role VARCHAR, p_id INT, p_hash VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF p_hash IS NULL OR p_hash NOT LIKE '$2y$%' THEN
        RAISE EXCEPTION 'Invalid password hash.';
    END IF;

    IF p_role = 'admin' THEN
        UPDATE admin SET password = p_hash
        WHERE admin_id = p_id AND password NOT LIKE '$2y$%';
    ELSIF p_role = 'staff' THEN
        UPDATE staff SET password = p_hash
        WHERE staff_id = p_id AND password NOT LIKE '$2y$%';
    ELSE
        RAISE EXCEPTION 'Unknown role "%".', p_role;
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_log_login(p_staff_id INT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = p_staff_id AND account_status = 'Active') THEN
        RAISE EXCEPTION 'Active staff member not found.';
    END IF;
    INSERT INTO activity_log (staff_id, activity_type, description)
    VALUES (p_staff_id, 'LOGIN', 'Logged in');
END;
$$;

CREATE OR REPLACE PROCEDURE sp_log_logout(p_staff_id INT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = p_staff_id) THEN
        RAISE EXCEPTION 'Staff member not found.';
    END IF;
    INSERT INTO activity_log (staff_id, activity_type, description)
    VALUES (p_staff_id, 'LOGOUT', 'Logged out');
END;
$$;

-- ---------- STAFF MANAGEMENT (admin only) ----------------------------
CREATE OR REPLACE PROCEDURE sp_create_staff(
    p_first_name VARCHAR, p_last_name VARCHAR, p_username VARCHAR, p_password_hash VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_user VARCHAR := LOWER(TRIM(p_username));
BEGIN
    IF NULLIF(TRIM(p_first_name), '') IS NULL OR NULLIF(TRIM(p_last_name), '') IS NULL
       OR NULLIF(v_user, '') IS NULL THEN
        RAISE EXCEPTION 'Name and username are required.';
    END IF;
    IF p_password_hash IS NULL OR p_password_hash NOT LIKE '$2y$%' THEN
        RAISE EXCEPTION 'Invalid password hash.';
    END IF;

    -- A duplicate username raises unique_violation (23505); the app shows "username taken".
    INSERT INTO staff (admin_id, first_name, last_name, username, email, password)
    VALUES ((SELECT MIN(admin_id) FROM admin), TRIM(p_first_name), TRIM(p_last_name),
            v_user, v_user || '@gym.local', p_password_hash);
END;
$$;

CREATE OR REPLACE PROCEDURE sp_set_staff_status(p_staff_id INT, p_active BOOLEAN)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = p_staff_id) THEN
        RAISE EXCEPTION 'Staff ID % not found.', p_staff_id;
    END IF;

    -- never leave the system without an active staff account
    IF NOT p_active AND NOT EXISTS (
        SELECT 1 FROM staff WHERE account_status = 'Active' AND staff_id <> p_staff_id) THEN
        RAISE EXCEPTION 'LAST_STAFF';
    END IF;

    UPDATE staff
    SET account_status = CASE WHEN p_active THEN 'Active' ELSE 'Inactive' END
    WHERE staff_id = p_staff_id;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_reset_staff_password(p_staff_id INT, p_password_hash VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF p_password_hash IS NULL OR p_password_hash NOT LIKE '$2y$%' THEN
        RAISE EXCEPTION 'Invalid password hash.';
    END IF;

    UPDATE staff SET password = p_password_hash WHERE staff_id = p_staff_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Staff ID % not found.', p_staff_id;
    END IF;
END;
$$;

-- ---------- PLAN PRICES (admin only) ---------------------------------
CREATE OR REPLACE PROCEDURE sp_update_plan_price(p_plan_id INT, p_price NUMERIC)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF p_price IS NULL OR p_price < 0 THEN
        RAISE EXCEPTION 'Prices must be zero or more.';
    END IF;

    UPDATE membership_plan SET price = p_price WHERE plan_id = p_plan_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Plan ID % not found.', p_plan_id;
    END IF;
END;
$$;

-- ---------- KIOSK ----------------------------------------------------
-- The kiosk may only see first/last name (to pick "which one are you?") and
-- its own welcome data. No table access, no email / phone / address.
CREATE OR REPLACE FUNCTION fn_kiosk_find_members(p_name VARCHAR)
RETURNS TABLE (member_id INT, first_name VARCHAR, last_name VARCHAR)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT m.member_id, m.first_name, m.last_name
    FROM member m
    WHERE NULLIF(TRIM(p_name), '') IS NOT NULL
      AND m.archived_at IS NULL
      AND (m.member_code ILIKE '%' || regexp_replace(TRIM(p_name), '([\\%_])', '\\\1', 'g') || '%'
           OR (m.first_name || ' ' || m.last_name)
              ILIKE '%' || regexp_replace(TRIM(p_name), '([\\%_])', '\\\1', 'g') || '%')
    ORDER BY m.first_name, m.last_name
    LIMIT 20;
$$;

CREATE OR REPLACE FUNCTION fn_kiosk_member_info(p_member_id INT)
RETURNS TABLE (first_name VARCHAR, photo_path VARCHAR)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT m.first_name,
           CASE WHEN m.archived_at IS NULL THEN m.photo_path END
    FROM member m
    WHERE m.member_id = p_member_id;
$$;

-- Everything the welcome screen shows, in one call
CREATE OR REPLACE FUNCTION fn_kiosk_welcome(p_member_id INT)
RETURNS TABLE (member_id INT, first_name VARCHAR, last_name VARCHAR,
               photo_path VARCHAR, expiration_date DATE, days_left INT)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT m.member_id, m.first_name, m.last_name, m.photo_path,
           ms.expiration_date, (ms.expiration_date - CURRENT_DATE)
    FROM member m
    LEFT JOIN LATERAL (
        SELECT x.expiration_date FROM membership x
        WHERE x.member_id = m.member_id
        ORDER BY x.expiration_date DESC LIMIT 1
    ) ms ON true
    WHERE m.member_id = p_member_id AND m.archived_at IS NULL;
$$;

-- ---------- ACTIVITIES PAGE: search + paging over the 1M-row attendance table ----------
-- The page used to test name, code, date text and time text in ONE big OR, which no
-- index can help, so every search read all 1,000,000 rows. Now the search is split:
--   * letters (name / member code)       -> find the matching members first, then use the attendance indexes
--   * a whole date, e.g. 12-13-2026       -> range lookup on check_in (index)
--   * a whole time, e.g. 3:05 PM          -> time-of-day lookup on check_in / check_out (index)
--   * anything else starting with a digit, ':' or '-', or AM / PM
--                                         -> also checks the date and time text (full scan, slower)
CREATE OR REPLACE FUNCTION fn_search_attendance(
    p_search VARCHAR DEFAULT NULL, p_limit INT DEFAULT 25, p_offset INT DEFAULT 0)
RETURNS TABLE (full_name TEXT, member_code VARCHAR, check_in TIMESTAMP,
               check_out TIMESTAMP, auto_logout BOOLEAN)
LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_term TEXT := NULLIF(TRIM(p_search), '');
    v_pat  TEXT;
    v_date DATE;
    v_time TIME;
    v_hm   TEXT[];
    v_ids  INT[];
BEGIN
    IF v_term IS NULL THEN                                   -- no search: newest first
        RETURN QUERY
        SELECT m.first_name || ' ' || m.last_name, m.member_code, a.check_in, a.check_out, a.auto_logout
        FROM attendance a JOIN member m ON m.member_id = a.member_id
        ORDER BY a.check_in DESC LIMIT p_limit OFFSET p_offset;
        RETURN;
    END IF;

    v_pat := '%' || regexp_replace(v_term, '([\\%_])', '\\\1', 'g') || '%';

    IF v_term ~ '^[0-9]{2}-[0-9]{2}-[0-9]{4}$' THEN          -- a whole date
        BEGIN
            v_date := to_date(v_term, 'MM-DD-YYYY');
        EXCEPTION WHEN others THEN
            RETURN;                                          -- e.g. 13-45-2026: matches nothing
        END;
        RETURN QUERY
        SELECT m.first_name || ' ' || m.last_name, m.member_code, a.check_in, a.check_out, a.auto_logout
        FROM attendance a JOIN member m ON m.member_id = a.member_id
        WHERE a.check_in >= v_date AND a.check_in < v_date + 1
        ORDER BY a.check_in DESC LIMIT p_limit OFFSET p_offset;

    ELSIF v_term ~* '^[0-9]{1,2}:[0-9]{2} ?[ap]m$' THEN      -- a whole time, e.g. 3:05 PM
        v_hm := regexp_match(v_term, '^([0-9]{1,2}):([0-9]{2}) ?([apAP])[mM]$');
        IF v_hm[1]::INT NOT BETWEEN 1 AND 12 OR v_hm[2]::INT > 59 THEN
            RETURN;
        END IF;
        v_time := make_time((v_hm[1]::INT % 12) + CASE WHEN upper(v_hm[3]) = 'P' THEN 12 ELSE 0 END,
                            v_hm[2]::INT, 0);
        RETURN QUERY
        SELECT m.first_name || ' ' || m.last_name, m.member_code, a.check_in, a.check_out, a.auto_logout
        FROM attendance a JOIN member m ON m.member_id = a.member_id
        WHERE (a.check_in::TIME  >= v_time AND a.check_in::TIME  < v_time + INTERVAL '1 minute')
           OR (a.check_out::TIME >= v_time AND a.check_out::TIME < v_time + INTERVAL '1 minute')
        ORDER BY a.check_in DESC LIMIT p_limit OFFSET p_offset;

    ELSIF v_term ~ '^[0-9:-]' OR v_term ~* '^(a|p|m|am|pm)$' THEN   -- could be part of a time / date
        RETURN QUERY
        SELECT m.first_name || ' ' || m.last_name, m.member_code, a.check_in, a.check_out, a.auto_logout
        FROM attendance a JOIN member m ON m.member_id = a.member_id
        WHERE m.member_code ILIKE v_pat
           OR (m.first_name || ' ' || m.last_name) ILIKE v_pat
           OR to_char(a.check_in,  'MM-DD-YYYY')    ILIKE v_pat
           OR to_char(a.check_in,  'FMHH12:MI AM')  ILIKE v_pat
           OR to_char(a.check_out, 'FMHH12:MI AM')  ILIKE v_pat
        ORDER BY a.check_in DESC LIMIT p_limit OFFSET p_offset;

    ELSE                                                     -- name or member code
        SELECT array_agg(x.member_id) INTO v_ids FROM member x
        WHERE x.member_code ILIKE v_pat OR (x.first_name || ' ' || x.last_name) ILIKE v_pat;

        IF v_ids IS NULL THEN                                -- nobody matches: stop right here
            RETURN;
        END IF;

        IF cardinality(v_ids) <= 50 THEN
            -- few members: take each member's newest visits from the (member_id, check_in) index, then merge
            RETURN QUERY
            SELECT m.first_name || ' ' || m.last_name, m.member_code, t.check_in, t.check_out, t.auto_logout
            FROM unnest(v_ids) AS u(id)
            CROSS JOIN LATERAL (
                SELECT a.member_id, a.check_in, a.check_out, a.auto_logout
                FROM attendance a WHERE a.member_id = u.id
                ORDER BY a.check_in DESC LIMIT p_limit + p_offset) t
            JOIN member m ON m.member_id = t.member_id
            ORDER BY t.check_in DESC LIMIT p_limit OFFSET p_offset;
        ELSE
            -- many members match: matches are everywhere, so walking newest-first finds them quickly
            RETURN QUERY
            SELECT m.first_name || ' ' || m.last_name, m.member_code, a.check_in, a.check_out, a.auto_logout
            FROM attendance a JOIN member m ON m.member_id = a.member_id
            WHERE a.member_id = ANY (v_ids)
            ORDER BY a.check_in DESC LIMIT p_limit OFFSET p_offset;
        END IF;
    END IF;
END;
$$;

-- Same search, but only counts (for "Showing 1-25 of N" and the page numbers)
CREATE OR REPLACE FUNCTION fn_count_attendance(p_search VARCHAR DEFAULT NULL)
RETURNS BIGINT
LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_term  TEXT := NULLIF(TRIM(p_search), '');
    v_pat   TEXT;
    v_date  DATE;
    v_time  TIME;
    v_hm    TEXT[];
    v_ids   INT[];
    v_count BIGINT;
BEGIN
    IF v_term IS NULL THEN
        SELECT COUNT(*) INTO v_count FROM attendance;
        RETURN v_count;
    END IF;

    v_pat := '%' || regexp_replace(v_term, '([\\%_])', '\\\1', 'g') || '%';

    IF v_term ~ '^[0-9]{2}-[0-9]{2}-[0-9]{4}$' THEN
        BEGIN
            v_date := to_date(v_term, 'MM-DD-YYYY');
        EXCEPTION WHEN others THEN
            RETURN 0;
        END;
        SELECT COUNT(*) INTO v_count FROM attendance a
        WHERE a.check_in >= v_date AND a.check_in < v_date + 1;

    ELSIF v_term ~* '^[0-9]{1,2}:[0-9]{2} ?[ap]m$' THEN
        v_hm := regexp_match(v_term, '^([0-9]{1,2}):([0-9]{2}) ?([apAP])[mM]$');
        IF v_hm[1]::INT NOT BETWEEN 1 AND 12 OR v_hm[2]::INT > 59 THEN
            RETURN 0;
        END IF;
        v_time := make_time((v_hm[1]::INT % 12) + CASE WHEN upper(v_hm[3]) = 'P' THEN 12 ELSE 0 END,
                            v_hm[2]::INT, 0);
        SELECT COUNT(*) INTO v_count FROM attendance a
        WHERE (a.check_in::TIME  >= v_time AND a.check_in::TIME  < v_time + INTERVAL '1 minute')
           OR (a.check_out::TIME >= v_time AND a.check_out::TIME < v_time + INTERVAL '1 minute');

    ELSIF v_term ~ '^[0-9:-]' OR v_term ~* '^(a|p|m|am|pm)$' THEN
        SELECT COUNT(*) INTO v_count
        FROM attendance a JOIN member m ON m.member_id = a.member_id
        WHERE m.member_code ILIKE v_pat
           OR (m.first_name || ' ' || m.last_name) ILIKE v_pat
           OR to_char(a.check_in,  'MM-DD-YYYY')    ILIKE v_pat
           OR to_char(a.check_in,  'FMHH12:MI AM')  ILIKE v_pat
           OR to_char(a.check_out, 'FMHH12:MI AM')  ILIKE v_pat;

    ELSE
        SELECT array_agg(x.member_id) INTO v_ids FROM member x
        WHERE x.member_code ILIKE v_pat OR (x.first_name || ' ' || x.last_name) ILIKE v_pat;

        IF v_ids IS NULL THEN
            RETURN 0;
        END IF;
        SELECT COUNT(*) INTO v_count FROM attendance a WHERE a.member_id = ANY (v_ids);
    END IF;

    RETURN v_count;
END;
$$;
