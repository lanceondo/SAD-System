CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Makes "contains" searches fast on 1M rows
CREATE INDEX IF NOT EXISTS idx_member_code_trgm
    ON member USING gin (member_code gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_member_fullname_trgm
    ON member USING gin ((first_name || ' ' || last_name) gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_member_archived_at
    ON member (archived_at) WHERE archived_at IS NOT NULL;

-- Active members: one page of results (search is optional)
CREATE OR REPLACE FUNCTION fn_search_members(
    p_search VARCHAR DEFAULT NULL, p_limit INT DEFAULT 25, p_offset INT DEFAULT 0)
RETURNS TABLE (member_id INT, member_code VARCHAR, first_name VARCHAR, last_name VARCHAR,
               full_name TEXT, contact_number VARCHAR, email VARCHAR, address TEXT,
               photo_path VARCHAR, plan_name VARCHAR, expiration_date DATE)
LANGUAGE sql STABLE AS $$
    SELECT m.member_id, m.member_code, m.first_name, m.last_name,
           m.first_name || ' ' || m.last_name,
           m.contact_number, m.email, m.address, m.photo_path,
           p.plan_name, ms.expiration_date
    FROM (
        SELECT x.* FROM member x
        WHERE x.archived_at IS NULL
          AND (NULLIF(TRIM(p_search), '') IS NULL
               OR x.member_code ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%'
               OR (x.first_name || ' ' || x.last_name)
                  ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%')
        ORDER BY x.member_id DESC
        LIMIT p_limit OFFSET p_offset
    ) m
    LEFT JOIN LATERAL (
        SELECT y.plan_id, y.expiration_date
        FROM membership y
        WHERE y.member_id = m.member_id
        ORDER BY y.expiration_date DESC
        LIMIT 1
    ) ms ON true
    LEFT JOIN membership_plan p ON p.plan_id = ms.plan_id
    ORDER BY m.member_id DESC;
$$;

-- Archived members: same idea
CREATE OR REPLACE FUNCTION fn_search_archived_members(
    p_search VARCHAR DEFAULT NULL, p_limit INT DEFAULT 25, p_offset INT DEFAULT 0)
RETURNS TABLE (member_id INT, full_name TEXT, member_code VARCHAR, archived_at TIMESTAMP)
LANGUAGE sql STABLE AS $$
    SELECT m.member_id, m.first_name || ' ' || m.last_name, m.member_code, m.archived_at
    FROM member m
    WHERE m.archived_at IS NOT NULL
      AND (NULLIF(TRIM(p_search), '') IS NULL
           OR m.member_code ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%'
           OR (m.first_name || ' ' || m.last_name)
              ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%')
    ORDER BY m.archived_at DESC
    LIMIT p_limit OFFSET p_offset;
$$;

-- Total matches, for the page numbers
CREATE OR REPLACE FUNCTION fn_count_members(p_search VARCHAR DEFAULT NULL, p_archived BOOLEAN DEFAULT FALSE)
RETURNS BIGINT LANGUAGE sql STABLE AS $$
    SELECT COUNT(*) FROM member m
    WHERE (m.archived_at IS NOT NULL) = p_archived
      AND (NULLIF(TRIM(p_search), '') IS NULL
           OR m.member_code ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%'
           OR (m.first_name || ' ' || m.last_name)
              ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%');
$$;

GRANT EXECUTE ON FUNCTION fn_search_members(VARCHAR, INT, INT) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_search_archived_members(VARCHAR, INT, INT) TO gym_staff_role;
GRANT EXECUTE ON FUNCTION fn_count_members(VARCHAR, BOOLEAN) TO gym_staff_role;