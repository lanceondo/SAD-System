INSERT INTO
    admin (first_name, last_name, username, email, password)
VALUES
    (
        'System',
        'Admin',
        'superadmin',
        'admin@gym.local',
        'admin123'
    ) ON CONFLICT (username) DO NOTHING;

INSERT INTO
    staff (
        admin_id,
        first_name,
        last_name,
        username,
        email,
        password
    )
SELECT
    admin_id,
    'Front',
    'Desk',
    'staff1',
    'staff1@gym.local',
    'staff123'
FROM
    admin
WHERE
    username = 'superadmin' ON CONFLICT (username) DO NOTHING;

INSERT INTO
    member (
        staff_id,
        member_code,
        first_name,
        last_name,
        contact_number,
        email,
        address
    )
SELECT
    staff_id,
    'M-001',
    'Juan',
    'Dela Cruz',
    '09171234567',
    'juan@example.com',
    'Sto. Tomas, Batangas'
FROM
    staff
WHERE
    username = 'staff1' ON CONFLICT (member_code) DO NOTHING;

INSERT INTO
    member (
        staff_id,
        member_code,
        first_name,
        last_name,
        contact_number,
        email,
        address
    )
SELECT
    staff_id,
    'M-002',
    'Maria',
    'Santos',
    '09187654321',
    'maria@example.com',
    'Tanauan, Batangas'
FROM
    staff
WHERE
    username = 'staff1' ON CONFLICT (member_code) DO NOTHING;

INSERT INTO
    membership_plan (plan_name, duration_days, price)
VALUES
    ('Daily Pass', 1, 100.00),
    ('Monthly Basic', 30, 1200.00),
    ('Annual VIP', 365, 12000.00) ON CONFLICT (plan_name) DO NOTHING;