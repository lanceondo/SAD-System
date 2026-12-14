ALTER TABLE member ADD COLUMN IF NOT EXISTS archived_at TIMESTAMP NULL;

-- Member lists now skip archived members
CREATE OR REPLACE FUNCTION fn_get_members(p_search VARCHAR DEFAULT NULL)
RETURNS SETOF member LANGUAGE sql STABLE AS $$
    SELECT * FROM member
    WHERE archived_at IS NULL
      AND (p_search IS NULL
           OR CONCAT_WS(' ', member_code, first_name, last_name) ILIKE '%' || TRIM(p_search) || '%')
    ORDER BY member_id DESC;
$$;

CREATE OR REPLACE FUNCTION fn_get_member_list(p_search VARCHAR DEFAULT NULL)
RETURNS TABLE (member_id INT, full_name TEXT, plan_name VARCHAR, expiration_date DATE)
LANGUAGE sql STABLE AS $$
    SELECT m.member_id,
           m.first_name || ' ' || m.last_name,
           p.plan_name,
           ms.expiration_date
    FROM member m
    LEFT JOIN LATERAL (
        SELECT x.plan_id, x.expiration_date
        FROM membership x
        WHERE x.member_id = m.member_id
        ORDER BY x.expiration_date DESC
        LIMIT 1
    ) ms ON true
    LEFT JOIN membership_plan p ON p.plan_id = ms.plan_id
    WHERE m.archived_at IS NULL
      AND (p_search IS NULL
           OR CONCAT_WS(' ', m.member_code, m.first_name, m.last_name) ILIKE '%' || TRIM(p_search) || '%')
    ORDER BY m.member_id DESC;
$$;

CREATE OR REPLACE FUNCTION fn_get_archived_members()
RETURNS TABLE (member_id INT, full_name TEXT, member_code VARCHAR, archived_at TIMESTAMP)
LANGUAGE sql STABLE AS $$
    SELECT m.member_id, m.first_name || ' ' || m.last_name, m.member_code, m.archived_at
    FROM member m
    WHERE m.archived_at IS NOT NULL
    ORDER BY m.archived_at DESC;
$$;

CREATE OR REPLACE PROCEDURE sp_archive_member(p_member_id INT, p_staff_id INT)
LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);
    UPDATE member SET archived_at = CURRENT_TIMESTAMP
    WHERE member_id = p_member_id AND archived_at IS NULL;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Member not found or already archived.';
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_restore_member(p_member_id INT, p_staff_id INT)
LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);
    UPDATE member SET archived_at = NULL
    WHERE member_id = p_member_id AND archived_at IS NOT NULL;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Member not found or not archived.';
    END IF;
END;
$$;

-- The activity log now says "Archived" / "Restored" instead of "Updated"
CREATE OR REPLACE FUNCTION fn_log_member_activity()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_staff_id INT;
BEGIN
    v_staff_id := COALESCE(
        NULLIF(current_setting('app.current_staff_id', true), '')::INT,
        COALESCE(NEW.staff_id, OLD.staff_id)
    );

    IF TG_OP = 'INSERT' THEN
        INSERT INTO activity_log (staff_id, activity_type, description)
        VALUES (v_staff_id, 'CREATE_MEMBER', 'Registered '|| NEW.member_code || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.archived_at IS NULL AND NEW.archived_at IS NOT NULL THEN
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'ARCHIVE_MEMBER', 'Archived member ID ' || NEW.member_id || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        ELSIF OLD.archived_at IS NOT NULL AND NEW.archived_at IS NULL THEN
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'RESTORE_MEMBER', 'Restored member ID ' || NEW.member_id || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        ELSE
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'UPDATE_MEMBER', 'Updated member ID ' || NEW.member_id || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO activity_log (staff_id, activity_type, description)
        VALUES (v_staff_id, 'DELETE_MEMBER', 'Deleted member ID '|| OLD.member_id || ' (' || OLD.member_code || ')');
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

-- No payments for archived members
CREATE OR REPLACE PROCEDURE sp_record_payment(
    p_member_id INT, p_staff_id INT, p_plan_name VARCHAR, p_payment_method VARCHAR
)
LANGUAGE plpgsql AS $$
DECLARE
    v_plan          membership_plan%ROWTYPE;
    v_latest        DATE;
    v_start         DATE;
    v_type          VARCHAR;
    v_membership_id INT;
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    SELECT * INTO v_plan FROM membership_plan WHERE plan_name = p_plan_name;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Plan "%" not found.', p_plan_name;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;

    IF EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id AND archived_at IS NOT NULL) THEN
        RAISE EXCEPTION 'This member is archived. Restore them first.';
    END IF;

    SELECT MAX(expiration_date) INTO v_latest FROM membership WHERE member_id = p_member_id;

    IF v_latest IS NULL THEN
        v_type  := 'Purchase';
        v_start := CURRENT_DATE;
    ELSE
        v_type  := 'Renewal';
        v_start := GREATEST(CURRENT_DATE, v_latest + 1);
    END IF;

    INSERT INTO membership (member_id, plan_id, start_date, expiration_date, status)
    VALUES (p_member_id, v_plan.plan_id, v_start, v_start + v_plan.duration_days, 'Pending')
    RETURNING membership_id INTO v_membership_id;

    INSERT INTO payment (membership_id, staff_id, amount, payment_method, payment_type, reference_number)
    VALUES (v_membership_id, p_staff_id, v_plan.price, p_payment_method, v_type,
            'PAY-' || to_char(now(), 'YYYYMMDDHH24MISS') || '-' || v_membership_id);
END;
$$;

-- No kiosk check-in for archived members
CREATE OR REPLACE PROCEDURE sp_check_in(p_member_id INT)
LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
    PERFORM fn_close_stale_attendance();

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    IF EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id AND archived_at IS NOT NULL) THEN
        RAISE EXCEPTION 'ARCHIVED';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM membership
                   WHERE member_id = p_member_id
                     AND start_date <= CURRENT_DATE
                     AND expiration_date >= CURRENT_DATE) THEN
        RAISE EXCEPTION 'EXPIRED';
    END IF;

    IF EXISTS (SELECT 1 FROM attendance
               WHERE member_id = p_member_id
                 AND check_out IS NULL
                 AND check_in::date = CURRENT_DATE) THEN
        RAISE EXCEPTION 'ALREADY';
    END IF;

    INSERT INTO attendance (member_id) VALUES (p_member_id);
END;
$$;

GRANT EXECUTE ON PROCEDURE sp_archive_member(INT, INT) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_restore_member(INT, INT) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_get_archived_members() TO gym_staff_role;