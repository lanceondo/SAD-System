DROP INDEX IF EXISTS idx_attendance_member_checkin;

CREATE INDEX idx_attendance_member_checkin
ON attendance (member_id, check_in DESC)
INCLUDE (attendance_id, check_out);

CREATE INDEX IF NOT EXISTS idx_attendance_checkin
ON attendance (check_in DESC);

CREATE INDEX IF NOT EXISTS idx_membership_member_status
ON membership (member_id, status, expiration_date);

CREATE INDEX IF NOT EXISTS idx_payment_membership_datetime
ON payment (membership_id, payment_datetime DESC);

ANALYZE attendance;
ANALYZE membership;
ANALYZE payment;