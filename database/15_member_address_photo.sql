ALTER TABLE member
    ADD COLUMN IF NOT EXISTS street     VARCHAR(200),
    ADD COLUMN IF NOT EXISTS barangay   VARCHAR(150),
    ADD COLUMN IF NOT EXISTS city       VARCHAR(150),
    ADD COLUMN IF NOT EXISTS province   VARCHAR(150),
    ADD COLUMN IF NOT EXISTS region     VARCHAR(150),
    ADD COLUMN IF NOT EXISTS photo_path VARCHAR(255);

-- Recreate so "SELECT *" picks up the new columns
CREATE OR REPLACE FUNCTION fn_get_members(p_search VARCHAR DEFAULT NULL)
RETURNS SETOF member LANGUAGE sql STABLE AS $$
    SELECT * FROM member
    WHERE archived_at IS NULL
      AND (p_search IS NULL
           OR CONCAT_WS(' ', member_code, first_name, last_name) ILIKE '%' || TRIM(p_search) || '%')
    ORDER BY member_id DESC;
$$;

DROP PROCEDURE IF EXISTS sp_create_member(INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT);
DROP PROCEDURE IF EXISTS sp_update_member(INT, INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT);

CREATE OR REPLACE PROCEDURE sp_create_member(
    p_staff_id INT, p_member_code VARCHAR, p_first_name VARCHAR, p_last_name VARCHAR,
    p_contact_number VARCHAR, p_email VARCHAR,
    p_street VARCHAR, p_region VARCHAR, p_province VARCHAR, p_city VARCHAR, p_barangay VARCHAR,
    p_photo_path VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_address TEXT;
BEGIN
    -- province may be empty (Metro Manila has none)
    IF EXISTS (
        SELECT 1 FROM unnest(ARRAY[p_member_code, p_first_name, p_last_name, p_contact_number,
                                   p_email, p_street, p_region, p_city, p_barangay]) v
        WHERE NULLIF(TRIM(v), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'All member fields are required.';
    END IF;

    PERFORM fn_assert_active_staff(p_staff_id);

    v_address := CONCAT_WS(', ', TRIM(p_street), TRIM(p_barangay), TRIM(p_city),
                           COALESCE(NULLIF(TRIM(p_province), ''), TRIM(p_region)));

    INSERT INTO member (staff_id, member_code, first_name, last_name, contact_number, email,
                        address, street, barangay, city, province, region, photo_path)
    VALUES (p_staff_id, UPPER(TRIM(p_member_code)), TRIM(p_first_name), TRIM(p_last_name),
            TRIM(p_contact_number), LOWER(TRIM(p_email)),
            v_address, TRIM(p_street), TRIM(p_barangay), TRIM(p_city),
            NULLIF(TRIM(p_province), ''), TRIM(p_region), p_photo_path);
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Member code "%" already exists.', UPPER(TRIM(p_member_code));
END;
$$;

-- Address params NULL = keep the current address. Photo NULL = keep the current photo.
CREATE OR REPLACE PROCEDURE sp_update_member(
    p_member_id INT, p_staff_id INT, p_first_name VARCHAR, p_last_name VARCHAR,
    p_contact_number VARCHAR, p_email VARCHAR,
    p_street VARCHAR DEFAULT NULL, p_region VARCHAR DEFAULT NULL, p_province VARCHAR DEFAULT NULL,
    p_city VARCHAR DEFAULT NULL, p_barangay VARCHAR DEFAULT NULL, p_photo_path VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_change  BOOLEAN := NULLIF(TRIM(COALESCE(p_region, '')), '') IS NOT NULL;
    v_address TEXT;
BEGIN
    IF EXISTS (
        SELECT 1 FROM unnest(ARRAY[p_first_name, p_last_name, p_contact_number, p_email]) v
        WHERE NULLIF(TRIM(v), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'All member fields are required for update.';
    END IF;

    IF v_change THEN
        IF NULLIF(TRIM(COALESCE(p_street, '')), '') IS NULL
           OR NULLIF(TRIM(COALESCE(p_city, '')), '') IS NULL
           OR NULLIF(TRIM(COALESCE(p_barangay, '')), '') IS NULL THEN
            RAISE EXCEPTION 'Please complete the address.';
        END IF;
        v_address := CONCAT_WS(', ', TRIM(p_street), TRIM(p_barangay), TRIM(p_city),
                               COALESCE(NULLIF(TRIM(p_province), ''), TRIM(p_region)));
    END IF;

    PERFORM fn_assert_active_staff(p_staff_id);

    UPDATE member
    SET first_name     = TRIM(p_first_name),
        last_name      = TRIM(p_last_name),
        contact_number = TRIM(p_contact_number),
        email          = LOWER(TRIM(p_email)),
        address        = CASE WHEN v_change THEN v_address ELSE address END,
        street         = CASE WHEN v_change THEN TRIM(p_street) ELSE street END,
        barangay       = CASE WHEN v_change THEN TRIM(p_barangay) ELSE barangay END,
        city           = CASE WHEN v_change THEN TRIM(p_city) ELSE city END,
        province       = CASE WHEN v_change THEN NULLIF(TRIM(p_province), '') ELSE province END,
        region         = CASE WHEN v_change THEN TRIM(p_region) ELSE region END,
        photo_path     = COALESCE(p_photo_path, photo_path)
    WHERE member_id = p_member_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;
END;
$$;

GRANT EXECUTE ON PROCEDURE sp_create_member(INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO gym_staff_role;
GRANT EXECUTE ON PROCEDURE sp_update_member(INT, INT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO gym_staff_role;