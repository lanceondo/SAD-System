CREATE OR REPLACE FUNCTION fn_assert_active_staff(p_staff_id INT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = p_staff_id AND account_status = 'Active') THEN
        RAISE EXCEPTION 'Active staff member not found.';
    END IF;
    PERFORM set_config('app.current_staff_id', p_staff_id::TEXT, true);
END $$;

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

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;

    IF EXISTS (SELECT 1 FROM membership WHERE member_id = p_member_id)
        OR EXISTS (SELECT 1 FROM attendance WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Cannot delete member ID % because it has membership or attendance records.', p_member_id;
    END IF;

    DELETE FROM member WHERE member_id = p_member_id;
END;
$$;