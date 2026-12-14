-- =====================================================================
-- 21  INDEXES  (query optimization)
--
-- Runs after the 1,000,000-row seed so the indexes are built on the loaded data.
-- Each index is named for the query it serves. Without them every one of those
-- queries has to read all 1,000,000 attendance rows.
-- =====================================================================

-- ---------- attendance (the 1M-row table) ----------
-- Newest-first lists (Activities page), "visits today", visits in a date range.
CREATE INDEX IF NOT EXISTS idx_attendance_check_in
    ON attendance (check_in DESC);

-- One member's visits, newest first. Also the index for the member_id foreign key.
CREATE INDEX IF NOT EXISTS idx_attendance_member_check_in
    ON attendance (member_id, check_in DESC);

-- Visits that are still open (nobody has checked out yet). Only a handful of rows
-- are ever open, so this index stays tiny. It serves the kiosk "already inside?"
-- check, check-out, and the sweep that closes yesterday's open visits.
CREATE INDEX IF NOT EXISTS idx_attendance_open
    ON attendance (member_id, check_in) WHERE check_out IS NULL;

-- Searching the Activities page for a whole time such as "3:05 PM" (login or logout time).
CREATE INDEX IF NOT EXISTS idx_attendance_check_in_time
    ON attendance ((check_in::TIME));
CREATE INDEX IF NOT EXISTS idx_attendance_check_out_time
    ON attendance ((check_out::TIME));

-- ---------- membership ----------
-- "Latest membership of this member", check-in validity, member list / profile.
-- Also the index for the member_id foreign key.
CREATE INDEX IF NOT EXISTS idx_membership_member_expiration
    ON membership (member_id, expiration_date DESC);

-- ---------- payment ----------
-- Joins from membership to its payments (and the membership_id foreign key).
CREATE INDEX IF NOT EXISTS idx_payment_membership
    ON payment (membership_id);

-- Payments list, newest first.
CREATE INDEX IF NOT EXISTS idx_payment_datetime
    ON payment (payment_datetime DESC);

-- ---------- activity_log ----------
-- Audit log, newest first.
CREATE INDEX IF NOT EXISTS idx_activity_log_logged_at
    ON activity_log (logged_at DESC);

-- Staff page: last login / logout of each staff member.
CREATE INDEX IF NOT EXISTS idx_activity_log_staff_type
    ON activity_log (staff_id, activity_type, logged_at DESC);

-- ---------- make the sweep index-friendly ----------
-- Same behaviour as before, but "check_in < CURRENT_DATE" lets PostgreSQL use the
-- index; "check_in::date < CURRENT_DATE" wraps the column in a cast and cannot.
-- (CREATE OR REPLACE resets the options, so SECURITY DEFINER is stated again.)
CREATE OR REPLACE FUNCTION fn_close_stale_attendance()
RETURNS VOID LANGUAGE sql
SECURITY DEFINER SET search_path = public, pg_temp AS $$
    UPDATE attendance
    SET check_out = check_in::date + TIME '23:59:59',
        auto_logout = TRUE
    WHERE check_out IS NULL
      AND check_in < CURRENT_DATE;
$$;

-- ---------- refresh statistics ----------
-- VACUUM also lets PostgreSQL answer COUNT(*) from the index alone.
VACUUM ANALYZE attendance;
ANALYZE member;
ANALYZE membership;
ANALYZE payment;
ANALYZE activity_log;
