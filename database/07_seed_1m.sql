WITH member_ids AS (
    SELECT array_agg(member_id ORDER BY member_id) AS ids
    FROM member
)
INSERT INTO attendance
    (member_id, check_in, check_out)
SELECT
    ids[((g - 1) % array_length(ids, 1)) + 1],
    CURRENT_TIMESTAMP - ((g % 365) || ' days')::INTERVAL - ((g % 12) || ' hours')::INTERVAL,
    CURRENT_TIMESTAMP - ((g % 365) || ' days')::INTERVAL - ((g % 12) || ' hours')::INTERVAL + INTERVAL '90 minutes'
FROM generate_series(1, 1000000) AS g
CROSS JOIN member_ids;

ANALYZE attendance;

SELECT COUNT(*) AS total_attendance_rows FROM attendance;