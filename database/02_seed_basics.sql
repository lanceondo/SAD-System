INSERT INTO admin (first_name, last_name, username, email, password)
VALUES ('System', 'Admin', 'superadmin', 'admin@gym.local', 'admin123')
ON CONFLICT (username) DO NOTHING;

INSERT INTO staff (admin_id, first_name, last_name, username, email, password)
SELECT admin_id, 'Front', 'Desk', 'staff1', 'staff1@gym.local', 'staff123'
FROM admin
WHERE username = 'superadmin'
ON CONFLICT (username) DO NOTHING;

INSERT INTO membership_plan (plan_name, duration_days, price)
VALUES
    ('Daily Pass', 1, 100.00),
    ('Monthly Basic', 30, 1200.00),
    ('Annual VIP', 365, 12000.00)
ON CONFLICT (plan_name) DO NOTHING;