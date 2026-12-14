CREATE OR REPLACE FUNCTION fn_get_plans()
RETURNS SETOF membership_plan LANGUAGE sql STABLE AS $$
    SELECT * FROM membership_plan ORDER BY price;
$$;

CREATE OR REPLACE FUNCTION fn_get_members(p_search VARCHAR DEFAULT NULL)
RETURNS SETOF member LANGUAGE sql STABLE AS $$
    SELECT * FROM member
    WHERE p_search IS NULL
       OR CONCAT_WS(' ', member_code, first_name, last_name) ILIKE '%' || TRIM(p_search) || '%'
    ORDER BY member_id DESC;
$$;