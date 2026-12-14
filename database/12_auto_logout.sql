-- Mark visits that were closed automatically
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS auto_logout BOOLEAN NOT NULL DEFAULT FALSE;

-- Close any visit from a previous day that was never logged out (at 11:59 PM that day)
CREATE OR REPLACE FUNCTION fn_close_stale_attendance()
RETURNS VOID LANGUAGE sql AS $$
    UPDATE attendance
    SET check_out = check_in::date + TIME '23:59:59',
        auto_logout = TRUE
    WHERE check_out IS NULL
      AND check_in::date < CURRENT_DATE;
$$;

CREATE OR REPLACE PROCEDURE sp_check_in(p_member_id INT)
LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
    PERFORM fn_close_stale_attendance();

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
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

CREATE OR REPLACE PROCEDURE sp_check_out(p_member_id INT)
LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
    PERFORM fn_close_stale_attendance();

    UPDATE attendance
    SET check_out = CURRENT_TIMESTAMP
    WHERE attendance_id = (
        SELECT attendance_id FROM attendance
        WHERE member_id = p_member_id AND check_out IS NULL
        ORDER BY check_in DESC LIMIT 1
    );

    IF NOT FOUND THEN
        RAISE EXCEPTION 'NOT_IN';
    END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION fn_close_stale_attendance() TO gym_staff_role;