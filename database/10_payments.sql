-- Make the plans match the website (Monthly, Quarterly, Annually)
UPDATE membership_plan SET plan_name = 'Monthly',   duration_days = 30,  price = 700 WHERE plan_name = 'Monthly Basic';
UPDATE membership_plan SET plan_name = 'Quarterly', duration_days = 90,  price = 2000 WHERE plan_name = 'Daily Pass';
UPDATE membership_plan SET plan_name = 'Annually',  duration_days = 365, price = 9600 WHERE plan_name = 'Annual VIP';

CREATE OR REPLACE PROCEDURE sp_record_payment(
    p_member_id INT, p_staff_id INT, p_plan_name VARCHAR, p_payment_method VARCHAR
)
LANGUAGE plpgsql AS $$
DECLARE
    v_plan          membership_plan%ROWTYPE;
    v_latest        DATE;
    v_start         DATE;
    v_type          VARCHAR;
    v_membership_id INT;
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);

    SELECT * INTO v_plan FROM membership_plan WHERE plan_name = p_plan_name;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Plan "%" not found.', p_plan_name;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;

    SELECT MAX(expiration_date) INTO v_latest FROM membership WHERE member_id = p_member_id;

    IF v_latest IS NULL THEN
        v_type  := 'Purchase';
        v_start := CURRENT_DATE;
    ELSE
        v_type  := 'Renewal';
        v_start := GREATEST(CURRENT_DATE, v_latest + 1);
    END IF;

    INSERT INTO membership (member_id, plan_id, start_date, expiration_date, status)
    VALUES (p_member_id, v_plan.plan_id, v_start, v_start + v_plan.duration_days, 'Pending')
    RETURNING membership_id INTO v_membership_id;

    INSERT INTO payment (membership_id, staff_id, amount, payment_method, payment_type, reference_number)
    VALUES (v_membership_id, p_staff_id, v_plan.price, p_payment_method, v_type,
            'PAY-' || to_char(now(), 'YYYYMMDDHH24MISS') || '-' || v_membership_id);
END;
$$;

GRANT EXECUTE ON PROCEDURE sp_record_payment(INT, INT, VARCHAR, VARCHAR) TO gym_staff_role;