-- =====================================================================
-- 20  SEED DATA  (runs last, as the database owner)
--
--   * 5 members: M-0001 Maria (already exists), M-0002 .. M-0005
--     M-0002 .. M-0004 have an active membership, so they can check in at the kiosk.
--     M-0005 has an EXPIRED membership, so you can demo the kiosk "expired" message.
--   * 12 months of monthly memberships + payments for every member
--   * 1,000,000 attendance rows spread across the 5 members, made with generate_series()
--
-- Safe to run again: members and history are only added if missing, and the
-- attendance rows are only added if the table is empty.
-- To load the 1M rows again on an existing database:  TRUNCATE attendance;  then run this file.
-- =====================================================================

BEGIN;

-- The payment trigger would mark every old membership "Active" and write a log
-- line for each seeded payment. Pause it while loading history (it is switched
-- back on before COMMIT, and the whole block is one transaction).
ALTER TABLE payment DISABLE TRIGGER trg_payment_after_insert;

-- ---------- 1. members ----------
INSERT INTO member (staff_id, member_code, first_name, last_name, contact_number, email, address,
                    street, barangay, city, province, region)
SELECT s.staff_id, v.code, v.first_name, v.last_name, v.phone, v.email,
       v.street || ', ' || v.barangay || ', ' || v.city || ', ' || v.province,
       v.street, v.barangay, v.city, v.province, 'CALABARZON'
FROM staff s,
     (VALUES
        ('M-0002', 'Juan',  'Dela Cruz', '0917 111 0002', 'juan.delacruz@example.com', '12 Rizal St.',    'San Gregorio', 'San Pablo City', 'Laguna'),
        ('M-0003', 'Ana',   'Reyes',     '0917 111 0003', 'ana.reyes@example.com',     '45 Mabini Ave.',  'Concepcion',   'San Pablo City', 'Laguna'),
        ('M-0004', 'Carlo', 'Mendoza',   '0917 111 0004', 'carlo.mendoza@example.com', '7 Luna St.',      'Santa Monica', 'San Pablo City', 'Laguna'),
        ('M-0005', 'Liza',  'Garcia',    '0917 111 0005', 'liza.garcia@example.com',   '88 Bonifacio St.','San Roque',    'San Pablo City', 'Laguna')
     ) AS v(code, first_name, last_name, phone, email, street, barangay, city, province)
WHERE s.username = 'staff1'
ON CONFLICT (member_code) DO NOTHING;

-- ---------- 2. 12 months of monthly memberships ----------
-- base = start of the newest membership. M-0005's newest one ended about a month ago.
INSERT INTO membership (member_id, plan_id, start_date, expiration_date, status)
SELECT m.member_id, p.plan_id,
       b.base - 31 * k, b.base - 31 * k + p.duration_days,
       CASE WHEN b.base - 31 * k + p.duration_days >= CURRENT_DATE THEN 'Active' ELSE 'Expired' END
FROM (VALUES ('M-0001', CURRENT_DATE,      1),    -- Maria already has her current membership (k = 0)
             ('M-0002', CURRENT_DATE - 10, 0),
             ('M-0003', CURRENT_DATE - 10, 0),
             ('M-0004', CURRENT_DATE - 10, 0),
             ('M-0005', CURRENT_DATE - 61, 0)) AS b(code, base, first_k)
JOIN member m          ON m.member_code = b.code
JOIN membership_plan p ON p.plan_name = 'Monthly'
CROSS JOIN LATERAL generate_series(b.first_k, 11) AS k
WHERE NOT EXISTS (SELECT 1 FROM membership x
                  WHERE x.member_id = m.member_id AND x.start_date < b.base);

-- ---------- 3. one payment for every membership that has none ----------
INSERT INTO payment (membership_id, staff_id, payment_datetime, amount, payment_method, payment_type, reference_number)
SELECT ms.membership_id, s.staff_id,
       ms.start_date::timestamp + INTERVAL '9 hours' + (ms.membership_id % 8) * INTERVAL '30 minutes',
       pl.price,
       CASE WHEN ms.membership_id % 2 = 0 THEN 'Cash' ELSE 'Online' END,
       CASE WHEN ms.start_date = (SELECT MIN(x.start_date) FROM membership x WHERE x.member_id = ms.member_id)
            THEN 'Purchase' ELSE 'Renewal' END,
       'SEED-' || ms.membership_id
FROM membership ms
JOIN membership_plan pl ON pl.plan_id = ms.plan_id
JOIN staff s            ON s.username = 'staff1'
WHERE NOT EXISTS (SELECT 1 FROM payment p WHERE p.membership_id = ms.membership_id);

ALTER TABLE payment ENABLE TRIGGER trg_payment_after_insert;

-- ---------- 4. 1,000,000 attendance rows with generate_series() ----------
-- Random member (of the 5), a random day in the past year (never today, so nobody
-- is left "still checked in"), arrival between 5:00 AM and 9:00 PM, stay of 30 - 150 minutes.
SELECT setseed(0.42);   -- same data every time

WITH ids AS (
    SELECT array_agg(member_id ORDER BY member_id) AS arr FROM member
), raw AS MATERIALIZED (
    SELECT ids.arr[1 + floor(random() * array_length(ids.arr, 1))::INT] AS member_id,
           (CURRENT_DATE - (1 + floor(random() * 365))::INT)
             + INTERVAL '5 hours'
             + floor(random() * 16 * 60) * INTERVAL '1 minute'              AS check_in,
           (30 + floor(random() * 120)) * INTERVAL '1 minute'                AS stay
    FROM generate_series(1, 1000000) AS g, ids
    WHERE NOT EXISTS (SELECT 1 FROM attendance)
)
INSERT INTO attendance (member_id, check_in, check_out)
SELECT member_id, check_in, check_in + stay FROM raw;

COMMIT;

-- ---------- 5. update planner statistics, then show what was loaded ----------
ANALYZE member;
ANALYZE membership;
ANALYZE payment;
ANALYZE attendance;

SELECT m.member_code, m.first_name || ' ' || m.last_name AS member,
       (SELECT MAX(expiration_date) FROM membership x WHERE x.member_id = m.member_id) AS membership_until,
       COUNT(a.*) AS visits
FROM member m
LEFT JOIN attendance a ON a.member_id = m.member_id
GROUP BY m.member_id ORDER BY m.member_id;

SELECT (SELECT COUNT(*) FROM attendance) AS attendance_rows,
       (SELECT COUNT(*) FROM membership) AS membership_rows,
       (SELECT COUNT(*) FROM payment)    AS payment_rows;
