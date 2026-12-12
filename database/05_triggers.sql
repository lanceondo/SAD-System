CREATE OR REPLACE FUNCTION fn_log_member_activity()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_staff_id INT;
BEGIN
    v_staff_id := COALESCE(
        NULLIF(current_setting('app.current_staff_id', true), '')::INT,
        COALESCE(NEW.staff_id, OLD.staff_id)
    );

    IF TG_OP = 'INSERT' THEN
        INSERT INTO activity_log (staff_id, activity_type, description)
        VALUES (v_staff_id, 'CREATE_MEMBER', 'Registered ' || NEW.member_code || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.deleted_at IS NULL AND NEW.deleted_at IS NOT NULL THEN
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'TRASH_MEMBER', 'Moved member ' || NEW.member_code || ' (' || NEW.first_name || ' ' || NEW.last_name || ') to trash');
        ELSIF OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS NULL THEN
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'RESTORE_MEMBER', 'Restored member ' || NEW.member_code || ' (' || NEW.first_name || ' ' || NEW.last_name || ') from trash');
        ELSE
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'UPDATE_MEMBER', 'Updated member ID ' || NEW.member_id || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO activity_log (staff_id, activity_type, description)
        VALUES (v_staff_id, 'DELETE_MEMBER', 'Permanently deleted member ID ' || OLD.member_id || ' (' || OLD.member_code || ')');
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_member_activity_log ON member;
CREATE TRIGGER trg_member_activity_log
AFTER INSERT OR UPDATE OR DELETE ON member
FOR EACH ROW EXECUTE FUNCTION fn_log_member_activity();

CREATE OR REPLACE FUNCTION fn_process_payment_triggers()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    UPDATE membership
    SET status = 'Active'
    WHERE membership_id = NEW.membership_id
      AND status <> 'Active';

    INSERT INTO activity_log (staff_id, activity_type, description)
    VALUES (
        NEW.staff_id,
        'RECORD_PAYMENT',
        'Recorded ' || NEW.payment_type || ' payment of ' || NEW.amount || ' via ' || NEW.payment_method || ' (Ref: ' || NEW.reference_number || ')'
    );

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_payment_after_insert ON payment;
CREATE TRIGGER trg_payment_after_insert
AFTER INSERT ON payment
FOR EACH ROW EXECUTE FUNCTION fn_process_payment_triggers();


CREATE OR REPLACE FUNCTION fn_log_membership_activity()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_staff_id INT;
BEGIN
    v_staff_id := NULLIF(current_setting('app.current_staff_id', true), '')::INT;

    IF v_staff_id IS NOT NULL AND OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO activity_log (staff_id, activity_type, description)
        VALUES (
            v_staff_id,
            'UPDATE_MEMBERSHIP_STATUS',
            'Changed membership ID ' || NEW.membership_id || ' status from ' || OLD.status || ' to ' || NEW.status
        );
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_membership_activity_log ON membership;
CREATE TRIGGER trg_membership_activity_log
AFTER UPDATE ON membership
FOR EACH ROW EXECUTE FUNCTION fn_log_membership_activity();