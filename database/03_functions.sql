CREATE OR REPLACE FUNCTION fn_get_plans()
RETURNS SETOF membership_plan LANGUAGE sql STABLE AS $$
    SELECT * FROM membership_plan ORDER BY price;
$$;

CREATE OR REPLACE FUNCTION fn_get_members(p_search VARCHAR DEFAULT NULL)
RETURNS SETOF member LANGUAGE sql STABLE AS $$
    SELECT * FROM member
    WHERE deleted_at IS NULL
      AND (p_search IS NULL
           OR CONCAT_WS(' ', member_code, first_name, last_name) ILIKE '%' || TRIM(p_search) || '%')
    ORDER BY member_id DESC;
$$;

CREATE OR REPLACE FUNCTION fn_get_member_list(p_search VARCHAR DEFAULT NULL)
RETURNS TABLE (
    member_id INT,
    member_code VARCHAR,
    full_name TEXT,
    plan_name VARCHAR,
    expiration_date DATE,
    status VARCHAR
) LANGUAGE sql STABLE AS $$
    SELECT
        m.member_id,
        m.member_code,
        m.first_name || ' ' || m.last_name AS full_name,
        mp.plan_name,
        ms.expiration_date,
        ms.status
    FROM member m
    LEFT JOIN LATERAL (
        SELECT plan_id, expiration_date, status
        FROM membership
        WHERE member_id = m.member_id
        ORDER BY expiration_date DESC, membership_id DESC
        LIMIT 1
    ) ms ON true
    LEFT JOIN membership_plan mp ON ms.plan_id = mp.plan_id
    WHERE m.deleted_at IS NULL
      AND (p_search IS NULL
           OR CONCAT_WS(' ', m.member_code, m.first_name, m.last_name) ILIKE '%' || TRIM(p_search) || '%')
    ORDER BY m.member_id DESC;
$$;

CREATE OR REPLACE FUNCTION fn_get_trashed_members()
RETURNS TABLE (
    member_id INT,
    member_code VARCHAR,
    full_name TEXT,
    contact_number VARCHAR,
    email VARCHAR,
    deleted_at TIMESTAMP,
    days_left INT
) LANGUAGE sql STABLE AS $$
    SELECT
        m.member_id,
        m.member_code,
        m.first_name || ' ' || m.last_name AS full_name,
        m.contact_number,
        m.email,
        m.deleted_at,
        GREATEST(0, 30 - EXTRACT(DAY FROM (CURRENT_TIMESTAMP - m.deleted_at))::INT) AS days_left
    FROM member m
    WHERE m.deleted_at IS NOT NULL
    ORDER BY m.deleted_at DESC;
$$;

CREATE OR REPLACE FUNCTION fn_get_memberships(p_status VARCHAR DEFAULT NULL)
RETURNS TABLE (
    membership_id INT,
    member_id INT,
    member_code VARCHAR,
    member_name TEXT,
    plan_id INT,
    plan_name VARCHAR,
    price NUMERIC,
    start_date DATE,
    expiration_date DATE,
    status VARCHAR
) LANGUAGE sql STABLE AS $$
    SELECT
        ms.membership_id,
        m.member_id,
        m.member_code,
        m.first_name || ' ' || m.last_name AS member_name,
        mp.plan_id,
        mp.plan_name,
        mp.price,
        ms.start_date,
        ms.expiration_date,
        ms.status
    FROM membership ms
    JOIN member m ON ms.member_id = m.member_id
    JOIN membership_plan mp ON ms.plan_id = mp.plan_id
    WHERE p_status IS NULL OR ms.status = p_status
    ORDER BY ms.membership_id DESC;
$$;

CREATE OR REPLACE FUNCTION fn_get_payments(p_member_id INT DEFAULT NULL)
RETURNS TABLE (
    transaction_id INT,
    membership_id INT,
    member_code VARCHAR,
    member_name TEXT,
    plan_name VARCHAR,
    staff_name TEXT,
    payment_datetime TIMESTAMP,
    amount NUMERIC,
    payment_method VARCHAR,
    payment_type VARCHAR,
    reference_number VARCHAR
) LANGUAGE sql STABLE AS $$
    SELECT
        p.transaction_id,
        p.membership_id,
        m.member_code,
        m.first_name || ' ' || m.last_name AS member_name,
        mp.plan_name,
        s.first_name || ' ' || s.last_name AS staff_name,
        p.payment_datetime,
        p.amount,
        p.payment_method,
        p.payment_type,
        p.reference_number
    FROM payment p
    JOIN membership ms ON p.membership_id = ms.membership_id
    JOIN member m ON ms.member_id = m.member_id
    JOIN membership_plan mp ON ms.plan_id = mp.plan_id
    JOIN staff s ON p.staff_id = s.staff_id
    WHERE p_member_id IS NULL OR m.member_id = p_member_id
    ORDER BY p.payment_datetime DESC;
$$;

CREATE OR REPLACE FUNCTION fn_get_dashboard_stats()
RETURNS TABLE (
    total_members BIGINT,
    active_memberships BIGINT,
    pending_memberships BIGINT,
    monthly_revenue NUMERIC,
    today_checkins BIGINT
) LANGUAGE sql STABLE AS $$
    SELECT
        (SELECT COUNT(*) FROM member WHERE deleted_at IS NULL),
        (SELECT COUNT(*) FROM membership WHERE status = 'Active' AND expiration_date >= CURRENT_DATE),
        (SELECT COUNT(*) FROM membership WHERE status = 'Pending'),
        (SELECT COALESCE(SUM(amount), 0) FROM payment
         WHERE DATE_TRUNC('month', payment_datetime) = DATE_TRUNC('month', CURRENT_DATE)),
        (SELECT COUNT(*) FROM attendance WHERE check_in::DATE = CURRENT_DATE);
$$;