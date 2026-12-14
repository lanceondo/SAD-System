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
    WHERE p_search IS NULL
       OR CONCAT_WS(' ', m.member_code, m.first_name, m.last_name) ILIKE '%' || TRIM(p_search) || '%'
    ORDER BY m.member_id DESC;
$$;

GRANT EXECUTE ON FUNCTION fn_get_member_list(VARCHAR) TO gym_staff_role;

-- One test member so the page isn't empty
INSERT INTO member (staff_id, member_code, first_name, last_name, contact_number, email, address)
SELECT staff_id, 'M-0001', 'Maria', 'Santos', '0917 000 0000', 'maria@example.com', '123 Sample St., City'
FROM staff WHERE username = 'staff1'
ON CONFLICT (member_code) DO NOTHING;

INSERT INTO membership (member_id, plan_id, start_date, expiration_date, status)
SELECT m.member_id, p.plan_id, CURRENT_DATE, CURRENT_DATE + 30, 'Active'
FROM member m, membership_plan p
WHERE m.member_code = 'M-0001' AND p.plan_name = 'Monthly Basic'
  AND NOT EXISTS (SELECT 1 FROM membership WHERE member_id = m.member_id);