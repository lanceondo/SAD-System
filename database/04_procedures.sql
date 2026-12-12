CREATE OR REPLACE FUNCTION fn_assert_active_staff(p_staff_id INT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = p_staff_id AND account_status = 'Active') THEN
        RAISE EXCEPTION 'Active staff member not found.';
    END IF;
    PERFORM set_config('app.current_staff_id', p_staff_id::TEXT, true);
END;
$$;

CREATE OR REPLACE PROCEDURE sp_create_member(
    p_staff_id INT, p_member_code VARCHAR, p_first_name VARCHAR,
    p_last_name VARCHAR, p_contact_number VARCHAR, p_email VARCHAR, p_address TEXT
)
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM unnest(ARRAY[p_member_code, p_first_name, p_last_name,
                                   p_contact_number, p_email, p_address]) v
        WHERE NULLIF(TRIM(v), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'All member fields are required.';
    END IF;

    PERFORM fn_assert_active_staff(p_staff_id);

    INSERT INTO member (staff_id, member_code, first_name, last_name,
                        contact_number, email, address)
    VALUES (p_staff_id, UPPER(TRIM(p_member_code)), TRIM(p_first_name), TRIM(p_last_name),
            TRIM(p_contact_number), LOWER(TRIM(p_email)), TRIM(p_address));
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Member code "%" already exists.', UPPER(TRIM(p_member_code));
END;
$$;

CREATE OR REPLACE PROCEDURE sp_update_member(
    p_member_id INT, p_staff_id INT, p_first_name VARCHAR,
    p_last_name VARCHAR, p_contact_number VARCHAR, p_email VARCHAR, p_address TEXT
)
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM unnest(ARRAY[p_first_name, p_last_name,
                                   p_contact_number, p_email, p_address]) v
        WHERE NULLIF(TRIM(v), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'All member fields are required for update.';
    END IF;

    PERFORM fn_assert_active_staff(p_staff_id);

    UPDATE member
    SET first_name     = TRIM(p_first_name),
        last_name      = TRIM(p_last_name),
        contact_number = TRIM(p_contact_number),
        email          = LOWER(TRIM(p_email)),
        address        = TRIM(p_address)
    WHERE member_id = p_member_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_delete_member(p_member_id INT, p_staff_id INT)
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    UPDATE member
    SET deleted_at = CURRENT_TIMESTAMP
    WHERE member_id = p_member_id
      AND deleted_at IS NULL;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active member ID % not found.', p_member_id;
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_restore_member(p_member_id INT, p_staff_id INT)
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    UPDATE member
    SET deleted_at = NULL
    WHERE member_id = p_member_id
      AND deleted_at IS NOT NULL;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Trashed member ID % not found.', p_member_id;
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_purge_expired_trash()
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM member m
    WHERE m.deleted_at IS NOT NULL
      AND m.deleted_at <= CURRENT_TIMESTAMP - INTERVAL '30 days'
      AND NOT EXISTS (SELECT 1 FROM membership ms WHERE ms.member_id = m.member_id)
      AND NOT EXISTS (SELECT 1 FROM attendance a WHERE a.member_id = m.member_id);
END;
$$;

CREATE OR REPLACE PROCEDURE sp_create_membership(
    p_staff_id INT,
    p_member_id INT,
    p_plan_id INT,
    p_start_date DATE DEFAULT CURRENT_DATE
)
LANGUAGE plpgsql AS $$
DECLARE
    v_duration INT;
    v_start DATE := COALESCE(p_start_date, CURRENT_DATE);
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;

    SELECT duration_days INTO v_duration
    FROM membership_plan
    WHERE plan_id = p_plan_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Membership plan ID % not found.', p_plan_id;
    END IF;

    INSERT INTO membership (member_id, plan_id, start_date, expiration_date, status)
    VALUES (p_member_id, p_plan_id, v_start, v_start + v_duration, 'Pending');
END;
$$;

CREATE OR REPLACE PROCEDURE sp_update_membership_status(
    p_staff_id INT,
    p_membership_id INT,
    p_status VARCHAR
)
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    IF p_status NOT IN ('Pending', 'Active', 'Expired') THEN
        RAISE EXCEPTION 'Invalid status. Must be Pending, Active, or Expired.';
    END IF;

    UPDATE membership
    SET status = p_status
    WHERE membership_id = p_membership_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Membership ID % not found.', p_membership_id;
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_record_payment(
    p_staff_id INT,
    p_membership_id INT,
    p_amount NUMERIC,
    p_payment_method VARCHAR,
    p_payment_type VARCHAR,
    p_reference_number VARCHAR
)
LANGUAGE plpgsql AS $$
DECLARE
    v_plan_duration INT;
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Payment amount must be greater than zero.';
    END IF;

    IF NULLIF(TRIM(p_payment_method), '') IS NULL OR NULLIF(TRIM(p_reference_number), '') IS NULL THEN
        RAISE EXCEPTION 'Payment method and reference number are required.';
    END IF;

    IF p_payment_type NOT IN ('Purchase', 'Renewal') THEN
        RAISE EXCEPTION 'Payment type must be Purchase or Renewal.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM membership WHERE membership_id = p_membership_id) THEN
        RAISE EXCEPTION 'Membership ID % not found.', p_membership_id;
    END IF;

    IF p_payment_type = 'Renewal' THEN
        SELECT mp.duration_days INTO v_plan_duration
        FROM membership ms
        JOIN membership_plan mp ON ms.plan_id = mp.plan_id
        WHERE ms.membership_id = p_membership_id;

        UPDATE membership
        SET expiration_date = GREATEST(expiration_date, CURRENT_DATE) + v_plan_duration
        WHERE membership_id = p_membership_id;
    END IF;

    INSERT INTO payment (membership_id, staff_id, amount, payment_method, payment_type, reference_number)
    VALUES (p_membership_id, p_staff_id, p_amount, TRIM(p_payment_method), p_payment_type, UPPER(TRIM(p_reference_number)));
END;
$$;

CREATE OR REPLACE PROCEDURE sp_log_attendance(
    p_staff_id INT,
    p_member_id INT
)
LANGUAGE plpgsql AS $$
DECLARE
    v_open_attendance_id INT;
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;

    SELECT attendance_id INTO v_open_attendance_id
    FROM attendance
    WHERE member_id = p_member_id AND check_out IS NULL
    ORDER BY check_in DESC
    LIMIT 1;

    IF v_open_attendance_id IS NOT NULL THEN
        UPDATE attendance
        SET check_out = CURRENT_TIMESTAMP
        WHERE attendance_id = v_open_attendance_id;
    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM membership
            WHERE member_id = p_member_id
              AND status = 'Active'
              AND expiration_date >= CURRENT_DATE
        ) THEN
            RAISE EXCEPTION 'Member ID % does not have an active, unexpired membership.', p_member_id;
        END IF;

        INSERT INTO attendance (member_id, check_in)
        VALUES (p_member_id, CURRENT_TIMESTAMP);
    END IF;
END;
$$;