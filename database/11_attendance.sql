-- Use Philippine time for dates and clock times
ALTER DATABASE gym_db SET timezone TO 'Asia/Manila';

CREATE OR REPLACE PROCEDURE sp_check_in(p_member_id INT)
LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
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

GRANT EXECUTE ON PROCEDURE sp_check_in(INT)  TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_check_out(INT) TO gym_staff_role;