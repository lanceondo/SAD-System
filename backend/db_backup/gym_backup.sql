--
-- PostgreSQL database dump
--

\restrict RpCjFWYODMpDu0cQga9lSOztPNigNYlufv4D53bMWzJ89jga9glvtmQFYHFc9tr

-- Dumped from database version 16.16 (Debian 16.16-1.pgdg13+1)
-- Dumped by pg_dump version 16.16 (Debian 16.16-1.pgdg13+1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- Name: fn_assert_active_staff(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_assert_active_staff(p_staff_id integer) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM staff WHERE staff_id = p_staff_id AND account_status = 'Active') THEN
        RAISE EXCEPTION 'Active staff member not found.';
    END IF;
    PERFORM set_config('app.current_staff_id', p_staff_id::TEXT, true);
END $$;


--
-- Name: fn_close_stale_attendance(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_close_stale_attendance() RETURNS void
    LANGUAGE sql
    AS $$
    UPDATE attendance
    SET check_out = check_in::date + TIME '23:59:59',
        auto_logout = TRUE
    WHERE check_out IS NULL
      AND check_in::date < CURRENT_DATE;
$$;


--
-- Name: fn_count_members(character varying, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_count_members(p_search character varying DEFAULT NULL::character varying, p_archived boolean DEFAULT false) RETURNS bigint
    LANGUAGE sql STABLE
    AS $$
    SELECT COUNT(*) FROM member m
    WHERE (m.archived_at IS NOT NULL) = p_archived
      AND (NULLIF(TRIM(p_search), '') IS NULL
           OR m.member_code ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%'
           OR (m.first_name || ' ' || m.last_name)
              ILIKE '%' || regexp_replace(TRIM(p_search), '([\\%_])', '\\\1', 'g') || '%');
$$;


--
-- Name: fn_get_archived_members(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_get_archived_members() RETURNS TABLE(member_id integer, full_name text, member_code character varying, archived_at timestamp without time zone)
    LANGUAGE sql STABLE
    AS $$
    SELECT m.member_id, m.first_name || ' ' || m.last_name, m.member_code, m.archived_at
    FROM member m
    WHERE m.archived_at IS NOT NULL
    ORDER BY m.archived_at DESC;
$$;


--
-- Name: fn_get_member_list(character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_get_member_list(p_search character varying DEFAULT NULL::character varying) RETURNS TABLE(member_id integer, full_name text, plan_name character varying, expiration_date date)
    LANGUAGE sql STABLE
    AS $$
    SELECT m.member_id,
           m.first_name || ' ' || m.last_name,
           p.plan_name,
           ms.expiration_date
    FROM member m
    LEFT JOIN LATERAL (
        SELECT x.plan_id, x.expiration_date
        FROM membership x
        WHERE x.member_id = m.member_id
        ORDER BY x.expiration_date DESC
        LIMIT 1
    ) ms ON true
    LEFT JOIN membership_plan p ON p.plan_id = ms.plan_id
    WHERE m.archived_at IS NULL
      AND (p_search IS NULL
           OR CONCAT_WS(' ', m.member_code, m.first_name, m.last_name) ILIKE '%' || TRIM(p_search) || '%')
    ORDER BY m.member_id DESC;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: member; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member (
    member_id integer NOT NULL,
    staff_id integer NOT NULL,
    member_code character varying(50) NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    contact_number character varying(30) NOT NULL,
    email character varying(150) NOT NULL,
    address text NOT NULL,
    registration_date date DEFAULT CURRENT_DATE NOT NULL,
    archived_at timestamp without time zone,
    street character varying(200),
    barangay character varying(150),
    city character varying(150),
    province character varying(150),
    region character varying(150),
    photo_path character varying(255)
);


--
-- Name: fn_get_members(character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_get_members(p_search character varying DEFAULT NULL::character varying) RETURNS SETOF public.member
    LANGUAGE sql STABLE
    AS $$
    SELECT * FROM member
    WHERE archived_at IS NULL
      AND (p_search IS NULL
           OR CONCAT_WS(' ', member_code, first_name, last_name) ILIKE '%' || TRIM(p_search) || '%')
    ORDER BY member_id DESC;
$$;


--
-- Name: membership_plan; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.membership_plan (
    plan_id integer NOT NULL,
    plan_name character varying(100) NOT NULL,
    duration_days integer NOT NULL,
    price numeric(10,2) NOT NULL,
    CONSTRAINT membership_plan_duration_days_check CHECK ((duration_days > 0)),
    CONSTRAINT membership_plan_price_check CHECK ((price >= (0)::numeric))
);


--
-- Name: fn_get_plans(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_get_plans() RETURNS SETOF public.membership_plan
    LANGUAGE sql STABLE
    AS $$
    SELECT * FROM membership_plan ORDER BY price;
$$;


--
-- Name: fn_log_member_activity(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_log_member_activity() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_staff_id INT;
BEGIN
    v_staff_id := COALESCE(
        NULLIF(current_setting('app.current_staff_id', true), '')::INT,
        COALESCE(NEW.staff_id, OLD.staff_id)
    );

    IF TG_OP = 'INSERT' THEN
        INSERT INTO activity_log (staff_id, activity_type, description)
        VALUES (v_staff_id, 'CREATE_MEMBER', 'Registered '|| NEW.member_code || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.archived_at IS NULL AND NEW.archived_at IS NOT NULL THEN
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'ARCHIVE_MEMBER', 'Archived member ID ' || NEW.member_id || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        ELSIF OLD.archived_at IS NOT NULL AND NEW.archived_at IS NULL THEN
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'RESTORE_MEMBER', 'Restored member ID ' || NEW.member_id || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        ELSE
            INSERT INTO activity_log (staff_id, activity_type, description)
            VALUES (v_staff_id, 'UPDATE_MEMBER', 'Updated member ID ' || NEW.member_id || ' (' || NEW.first_name || ' ' || NEW.last_name || ')');
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO activity_log (staff_id, activity_type, description)
        VALUES (v_staff_id, 'DELETE_MEMBER', 'Deleted member ID '|| OLD.member_id || ' (' || OLD.member_code || ')');
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;


--
-- Name: fn_process_payment_triggers(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_process_payment_triggers() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: fn_search_archived_members(character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_search_archived_members(p_search character varying DEFAULT NULL::character varying, p_limit integer DEFAULT 25, p_offset integer DEFAULT 0) RETURNS TABLE(member_id integer, full_name text, member_code character varying, archived_at timestamp without time zone)
    LANGUAGE sql STABLE
    AS $$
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


--
-- Name: fn_search_members(character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_search_members(p_search character varying DEFAULT NULL::character varying, p_limit integer DEFAULT 25, p_offset integer DEFAULT 0) RETURNS TABLE(member_id integer, member_code character varying, first_name character varying, last_name character varying, full_name text, contact_number character varying, email character varying, address text, photo_path character varying, plan_name character varying, expiration_date date)
    LANGUAGE sql STABLE
    AS $$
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


--
-- Name: sp_archive_member(integer, integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_archive_member(IN p_member_id integer, IN p_staff_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);
    UPDATE member SET archived_at = CURRENT_TIMESTAMP
    WHERE member_id = p_member_id AND archived_at IS NULL;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Member not found or already archived.';
    END IF;
END;
$$;


--
-- Name: sp_check_in(integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_check_in(IN p_member_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    PERFORM fn_close_stale_attendance();

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    IF EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id AND archived_at IS NOT NULL) THEN
        RAISE EXCEPTION 'ARCHIVED';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM membership
                   WHERE member_id = p_member_id
                     AND start_date <= CURRENT_DATE
                     AND expiration_date >= CURRENT_DATE) THEN
        RAISE EXCEPTION 'EXPIRED';
    END IF;

    IF EXISTS (SELECT 1 FROM attendance
               WHERE member_id = p_member_id
                 AND check_out IS NULL
                 AND check_in::date = CURRENT_DATE) THEN
        RAISE EXCEPTION 'ALREADY';
    END IF;

    INSERT INTO attendance (member_id) VALUES (p_member_id);
END;
$$;


--
-- Name: sp_check_out(integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_check_out(IN p_member_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    PERFORM fn_close_stale_attendance();

    UPDATE attendance
    SET check_out = CURRENT_TIMESTAMP
    WHERE attendance_id = (
        SELECT attendance_id FROM attendance
        WHERE member_id = p_member_id AND check_out IS NULL
        ORDER BY check_in DESC LIMIT 1
    );

    IF NOT FOUND THEN
        RAISE EXCEPTION 'NOT_IN';
    END IF;
END;
$$;


--
-- Name: sp_create_member(integer, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_create_member(IN p_staff_id integer, IN p_member_code character varying, IN p_first_name character varying, IN p_last_name character varying, IN p_contact_number character varying, IN p_email character varying, IN p_street character varying, IN p_region character varying, IN p_province character varying, IN p_city character varying, IN p_barangay character varying, IN p_photo_path character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_address TEXT;
BEGIN
    -- province may be empty (Metro Manila has none)
    IF EXISTS (
        SELECT 1 FROM unnest(ARRAY[p_member_code, p_first_name, p_last_name, p_contact_number,
                                   p_email, p_street, p_region, p_city, p_barangay]) v
        WHERE NULLIF(TRIM(v), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'All member fields are required.';
    END IF;

    PERFORM fn_assert_active_staff(p_staff_id);

    v_address := CONCAT_WS(', ', TRIM(p_street), TRIM(p_barangay), TRIM(p_city),
                           COALESCE(NULLIF(TRIM(p_province), ''), TRIM(p_region)));

    INSERT INTO member (staff_id, member_code, first_name, last_name, contact_number, email,
                        address, street, barangay, city, province, region, photo_path)
    VALUES (p_staff_id, UPPER(TRIM(p_member_code)), TRIM(p_first_name), TRIM(p_last_name),
            TRIM(p_contact_number), LOWER(TRIM(p_email)),
            v_address, TRIM(p_street), TRIM(p_barangay), TRIM(p_city),
            NULLIF(TRIM(p_province), ''), TRIM(p_region), p_photo_path);
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Member code "%" already exists.', UPPER(TRIM(p_member_code));
END;
$$;


--
-- Name: sp_delete_member(integer, integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_delete_member(IN p_member_id integer, IN p_staff_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);  

    IF NOT EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;

    IF EXISTS (SELECT 1 FROM membership WHERE member_id = p_member_id)
        OR EXISTS (SELECT 1 FROM attendance WHERE member_id = p_member_id) THEN
        RAISE EXCEPTION 'Cannot delete member ID % because it has membership or attendance records.', p_member_id;
    END IF;

    DELETE FROM member WHERE member_id = p_member_id;
END;
$$;


--
-- Name: sp_record_payment(integer, integer, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_record_payment(IN p_member_id integer, IN p_staff_id integer, IN p_plan_name character varying, IN p_payment_method character varying)
    LANGUAGE plpgsql
    AS $$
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

    IF EXISTS (SELECT 1 FROM member WHERE member_id = p_member_id AND archived_at IS NOT NULL) THEN
        RAISE EXCEPTION 'This member is archived. Restore them first.';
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


--
-- Name: sp_restore_member(integer, integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_restore_member(IN p_member_id integer, IN p_staff_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    PERFORM fn_assert_active_staff(p_staff_id);
    UPDATE member SET archived_at = NULL
    WHERE member_id = p_member_id AND archived_at IS NOT NULL;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Member not found or not archived.';
    END IF;
END;
$$;


--
-- Name: sp_update_member(integer, integer, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_update_member(IN p_member_id integer, IN p_staff_id integer, IN p_first_name character varying, IN p_last_name character varying, IN p_contact_number character varying, IN p_email character varying, IN p_street character varying DEFAULT NULL::character varying, IN p_region character varying DEFAULT NULL::character varying, IN p_province character varying DEFAULT NULL::character varying, IN p_city character varying DEFAULT NULL::character varying, IN p_barangay character varying DEFAULT NULL::character varying, IN p_photo_path character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_change  BOOLEAN := NULLIF(TRIM(COALESCE(p_region, '')), '') IS NOT NULL;
    v_address TEXT;
BEGIN
    IF EXISTS (
        SELECT 1 FROM unnest(ARRAY[p_first_name, p_last_name, p_contact_number, p_email]) v
        WHERE NULLIF(TRIM(v), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'All member fields are required for update.';
    END IF;

    IF v_change THEN
        IF NULLIF(TRIM(COALESCE(p_street, '')), '') IS NULL
           OR NULLIF(TRIM(COALESCE(p_city, '')), '') IS NULL
           OR NULLIF(TRIM(COALESCE(p_barangay, '')), '') IS NULL THEN
            RAISE EXCEPTION 'Please complete the address.';
        END IF;
        v_address := CONCAT_WS(', ', TRIM(p_street), TRIM(p_barangay), TRIM(p_city),
                               COALESCE(NULLIF(TRIM(p_province), ''), TRIM(p_region)));
    END IF;

    PERFORM fn_assert_active_staff(p_staff_id);

    UPDATE member
    SET first_name     = TRIM(p_first_name),
        last_name      = TRIM(p_last_name),
        contact_number = TRIM(p_contact_number),
        email          = LOWER(TRIM(p_email)),
        address        = CASE WHEN v_change THEN v_address ELSE address END,
        street         = CASE WHEN v_change THEN TRIM(p_street) ELSE street END,
        barangay       = CASE WHEN v_change THEN TRIM(p_barangay) ELSE barangay END,
        city           = CASE WHEN v_change THEN TRIM(p_city) ELSE city END,
        province       = CASE WHEN v_change THEN NULLIF(TRIM(p_province), '') ELSE province END,
        region         = CASE WHEN v_change THEN TRIM(p_region) ELSE region END,
        photo_path     = COALESCE(p_photo_path, photo_path)
    WHERE member_id = p_member_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Member ID % not found.', p_member_id;
    END IF;
END;
$$;


--
-- Name: activity_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activity_log (
    log_id integer NOT NULL,
    staff_id integer NOT NULL,
    activity_type character varying(100) NOT NULL,
    description text NOT NULL,
    logged_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: activity_log_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.activity_log ALTER COLUMN log_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.activity_log_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: admin; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin (
    admin_id integer NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    username character varying(100) NOT NULL,
    email character varying(150) NOT NULL,
    password character varying(255) NOT NULL,
    account_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    CONSTRAINT admin_account_status_check CHECK (((account_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying])::text[])))
);


--
-- Name: admin_admin_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.admin ALTER COLUMN admin_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.admin_admin_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: attendance; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attendance (
    attendance_id integer NOT NULL,
    member_id integer NOT NULL,
    check_in timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    check_out timestamp without time zone,
    auto_logout boolean DEFAULT false NOT NULL,
    CONSTRAINT attendance_check CHECK (((check_out IS NULL) OR (check_out >= check_in)))
);


--
-- Name: attendance_attendance_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.attendance ALTER COLUMN attendance_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.attendance_attendance_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: ha_test; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ha_test (
    id integer NOT NULL,
    note text
);


--
-- Name: ha_test_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ha_test_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ha_test_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ha_test_id_seq OWNED BY public.ha_test.id;


--
-- Name: member_member_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.member ALTER COLUMN member_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.member_member_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: membership; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.membership (
    membership_id integer NOT NULL,
    member_id integer NOT NULL,
    plan_id integer NOT NULL,
    start_date date NOT NULL,
    expiration_date date NOT NULL,
    status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    CONSTRAINT membership_check CHECK ((expiration_date >= start_date)),
    CONSTRAINT membership_status_check CHECK (((status)::text = ANY ((ARRAY['Pending'::character varying, 'Active'::character varying, 'Expired'::character varying])::text[])))
);


--
-- Name: membership_membership_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.membership ALTER COLUMN membership_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.membership_membership_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: membership_plan_plan_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.membership_plan ALTER COLUMN plan_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.membership_plan_plan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: payment; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment (
    transaction_id integer NOT NULL,
    membership_id integer NOT NULL,
    staff_id integer NOT NULL,
    payment_datetime timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    amount numeric(10,2) NOT NULL,
    payment_method character varying(50) NOT NULL,
    payment_type character varying(20) NOT NULL,
    reference_number character varying(100) NOT NULL,
    CONSTRAINT payment_amount_check CHECK ((amount >= (0)::numeric)),
    CONSTRAINT payment_payment_type_check CHECK (((payment_type)::text = ANY ((ARRAY['Purchase'::character varying, 'Renewal'::character varying])::text[])))
);


--
-- Name: payment_transaction_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.payment ALTER COLUMN transaction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.payment_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: staff; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staff (
    staff_id integer NOT NULL,
    admin_id integer NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    username character varying(100) NOT NULL,
    email character varying(150) NOT NULL,
    password character varying(255) NOT NULL,
    account_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    CONSTRAINT staff_account_status_check CHECK (((account_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying])::text[])))
);


--
-- Name: staff_staff_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.staff ALTER COLUMN staff_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.staff_staff_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: ha_test id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ha_test ALTER COLUMN id SET DEFAULT nextval('public.ha_test_id_seq'::regclass);


--
-- Data for Name: activity_log; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.activity_log (log_id, staff_id, activity_type, description, logged_at) FROM stdin;
1	1	CREATE_MEMBER	Registered M-0001 (Maria Santos)	2026-12-12 05:35:19.348861
2	1	CREATE_MEMBER	Registered M-0002 (Mak Laptap)	2026-12-12 06:17:08.02129
3	1	RECORD_PAYMENT	Recorded Purchase payment of 700.00 via Cash (Ref: PAY-20261212071808-2)	2026-12-12 07:18:08.541119
4	1	RECORD_PAYMENT	Recorded Renewal payment of 300.00 via Cash (Ref: PAY-20261212181129-3)	2026-12-12 18:11:29.282585
5	1	RECORD_PAYMENT	Recorded Renewal payment of 2000.00 via Cash (Ref: PAY-20261212181622-4)	2026-12-12 18:16:22.492714
6	1	RECORD_PAYMENT	Recorded Renewal payment of 300.00 via Cash (Ref: PAY-20261212181938-5)	2026-12-12 18:19:38.844108
7	1	LOGIN	Logged in	2026-12-12 18:34:04.445896
8	1	LOGIN	Logged in	2026-12-12 18:36:20.117863
9	1	LOGOUT	Logged out	2026-12-12 18:37:49.075046
10	2	LOGIN	Logged in	2026-12-12 18:38:32.123158
11	2	LOGIN	Logged in	2026-12-12 18:39:47.787301
12	2	LOGIN	Logged in	2026-12-12 18:43:00.018096
13	2	LOGIN	Logged in	2026-12-12 18:49:06.319999
14	2	LOGIN	Logged in	2026-12-12 18:55:41.494768
15	2	LOGOUT	Logged out	2026-12-12 18:56:02.853376
16	2	LOGIN	Logged in	2026-12-12 18:56:09.964322
17	1	RECORD_PAYMENT	Recorded Renewal payment of 9600.00 via Cash (Ref: PAY-20261212185743-6)	2026-12-12 18:57:43.134384
18	2	LOGOUT	Logged out	2026-12-12 18:57:48.000851
19	2	LOGIN	Logged in	2026-12-12 19:01:38.40635
20	2	LOGOUT	Logged out	2026-12-12 19:03:43.268118
21	2	LOGIN	Logged in	2026-12-12 19:07:27.300209
22	2	RECORD_PAYMENT	Recorded Renewal payment of 2000.00 via Cash (Ref: PAY-20261212190739-7)	2026-12-12 19:07:39.736319
23	2	LOGOUT	Logged out	2026-12-12 19:07:42.965282
24	2	LOGIN	Logged in	2026-12-12 19:12:38.945008
25	2	RECORD_PAYMENT	Recorded Renewal payment of 300.00 via Cash (Ref: PAY-20261212191254-8)	2026-12-12 19:12:54.653186
26	2	LOGOUT	Logged out	2026-12-12 19:12:58.613168
27	2	LOGIN	Logged in	2026-12-12 19:16:35.860238
28	2	LOGOUT	Logged out	2026-12-12 19:35:56.906354
29	2	LOGIN	Logged in	2026-12-12 19:44:27.862189
30	2	UPDATE_MEMBER	Updated member ID 2 (Mak Lap)	2026-12-12 19:44:37.645751
31	2	LOGOUT	Logged out	2026-12-12 19:44:40.80616
32	2	LOGIN	Logged in	2026-12-13 14:07:58.776367
33	2	RECORD_PAYMENT	Recorded Renewal payment of 9600.00 via Cash (Ref: PAY-20261213140820-9)	2026-12-13 14:08:20.33697
34	2	LOGOUT	Logged out	2026-12-13 14:09:48.693512
35	2	LOGIN	Logged in	2026-12-13 14:14:10.162169
36	2	RECORD_PAYMENT	Recorded Renewal payment of 300.00 via Cash (Ref: PAY-20261213141513-10)	2026-12-13 14:15:13.632644
37	2	LOGOUT	Logged out	2026-12-13 14:15:38.910418
38	2	LOGIN	Logged in	2026-12-13 14:19:22.984637
39	2	CREATE_MEMBER	Registered M-0003 (Marc Exconde)	2026-12-13 14:24:26.602642
40	2	RECORD_PAYMENT	Recorded Purchase payment of 300.00 via Cash (Ref: PAY-20261213142521-11)	2026-12-13 14:25:21.870887
41	2	LOGOUT	Logged out	2026-12-13 14:36:24.617567
42	1	CREATE_MEMBER	Registered M-0004 (Marc Exconde)	2026-12-13 14:39:59.73869
43	1	LOGIN	Logged in	2026-12-12 09:00:00
44	1	LOGIN	Logged in	2026-12-12 09:00:00
45	1	CREATE_MEMBER	Registered M-0005 (Charlie Rivera)	2026-12-13 15:26:30.297161
46	2	LOGIN	Logged in	2026-12-13 16:42:27.808706
47	2	LOGOUT	Logged out	2026-12-13 16:42:43.626821
48	1	ARCHIVE_MEMBER	Archived member ID 5 (Charlie Rivera)	2026-12-13 16:44:29.614495
49	1	RESTORE_MEMBER	Restored member ID 5 (Charlie Rivera)	2026-12-13 16:44:49.959216
50	1	ARCHIVE_MEMBER	Archived member ID 4 (Marc Exconde)	2026-12-13 16:44:54.893584
51	1	RESTORE_MEMBER	Restored member ID 4 (Marc Exconde)	2026-12-13 16:45:00.274186
52	2	LOGIN	Logged in	2026-12-13 16:46:14.188989
53	2	LOGOUT	Logged out	2026-12-13 17:19:31.084645
54	1	ARCHIVE_MEMBER	Archived member ID 5 (Charlie Rivera)	2026-12-13 17:19:43.996011
55	1	RESTORE_MEMBER	Restored member ID 5 (Charlie Rivera)	2026-12-13 17:19:51.06431
56	1	ARCHIVE_MEMBER	Archived member ID 5 (Charlie Rivera)	2026-12-13 18:13:08.799552
57	1	RESTORE_MEMBER	Restored member ID 5 (Charlie Rivera)	2026-12-13 18:13:12.824442
58	1	ARCHIVE_MEMBER	Archived member ID 4 (Marc Exconde)	2026-12-13 18:13:19.377631
59	1	ARCHIVE_MEMBER	Archived member ID 2 (Mak Lap)	2026-12-13 18:13:22.056097
60	2	LOGIN	Logged in	2026-12-13 18:13:37.468918
61	2	RESTORE_MEMBER	Restored member ID 2 (Mak Lap)	2026-12-13 18:13:44.628246
62	2	RESTORE_MEMBER	Restored member ID 4 (Marc Exconde)	2026-12-13 18:13:46.015907
63	2	ARCHIVE_MEMBER	Archived member ID 3 (Marc Exconde)	2026-12-13 18:13:49.901499
64	2	RESTORE_MEMBER	Restored member ID 3 (Marc Exconde)	2026-12-13 18:35:45.906316
65	2	RECORD_PAYMENT	Recorded Purchase payment of 700.00 via Cash (Ref: PAY-20261213185621-12)	2026-12-13 18:56:21.672424
66	1	UPDATE_MEMBER	Updated member ID 5 (Charlie Rivera)	2026-12-13 19:36:09.779636
67	1	UPDATE_MEMBER	Updated member ID 4 (Marc Exconde)	2026-12-13 19:42:20.193651
68	1	UPDATE_MEMBER	Updated member ID 5 (Charlie Rivera)	2026-12-13 20:02:41.053863
69	1	UPDATE_MEMBER	Updated member ID 5 (Charlie/./.'' Rivera)	2026-12-13 20:03:44.471481
70	1	UPDATE_MEMBER	Updated member ID 5 (Charlie Rivera)	2026-12-13 20:03:52.511846
71	1	UPDATE_MEMBER	Updated member ID 5 (Charlie.././././ Rivera)	2026-12-13 20:06:59.789854
72	1	UPDATE_MEMBER	Updated member ID 5 (Charlie Rivera)	2026-12-13 20:08:45.611828
73	2	LOGIN	Logged in	2026-12-13 20:13:08.447847
\.


--
-- Data for Name: admin; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.admin (admin_id, first_name, last_name, username, email, password, account_status) FROM stdin;
1	System	Admin	superadmin	admin@gym.local	$2y$10$my80vtxFmgEppdjIlf45LeWi5svIkngL33vtampbkBfje4e8Drb8m	Active
\.


--
-- Data for Name: ha_test; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ha_test (id, note) FROM stdin;
1	Synced from Primary
34	Written on Promoted Standby
\.


--
-- Data for Name: member; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.member (member_id, staff_id, member_code, first_name, last_name, contact_number, email, address, registration_date, archived_at, street, barangay, city, province, region, photo_path) FROM stdin;
1	1	M-0001	Maria	Santos	0917 000 0000	maria@example.com	123 Sample St., City	2026-12-12	\N	\N	\N	\N	\N	\N	\N
2	1	M-0002	Mak	Lap	09099929391	maklaptap@gmail.com	231,.	2026-12-12	\N	\N	\N	\N	\N	\N	\N
3	2	M-0003	Marc	Exconde	12345	123@gmail.com	Sur	2026-12-13	\N	\N	\N	\N	\N	\N	\N
4	1	M-0004	Marc	Exconde	-	marc@gmail.com	Sur	2026-12-13	\N	\N	\N	\N	\N	\N	\N
5	1	M-0005	Charlie	Rivera	09090909090	makmak@gmail.com	4232, San Isidro Sur, City of Sto. Tomas, Batangas	2026-12-13	\N	4232	San Isidro Sur	City of Sto. Tomas	Batangas	CALABARZON	uploads/members/ddc32293d63af9acf3f61c0296238207.jpg
\.


--
-- Data for Name: membership; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.membership (membership_id, member_id, plan_id, start_date, expiration_date, status) FROM stdin;
1	1	2	2026-12-12	2027-01-11	Active
2	2	2	2026-12-12	2026-12-14	Active
3	2	2	2026-12-15	2027-01-14	Active
4	1	1	2027-01-12	2027-04-12	Active
5	1	2	2027-04-13	2027-05-13	Active
6	1	3	2027-05-14	2028-05-13	Active
7	1	1	2028-05-14	2028-08-12	Active
8	2	2	2027-01-15	2027-02-14	Active
9	2	3	2027-02-15	2028-02-15	Active
10	2	2	2028-02-16	2028-03-17	Active
11	3	2	2026-12-13	2027-01-12	Active
12	5	2	2026-12-13	2027-01-12	Active
\.


--
-- Data for Name: membership_plan; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.membership_plan (plan_id, plan_name, duration_days, price) FROM stdin;
2	Monthly	30	700.00
1	Quarterly	90	1000.00
3	Annually	365	9600.00
\.


--
-- Data for Name: payment; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.payment (transaction_id, membership_id, staff_id, payment_datetime, amount, payment_method, payment_type, reference_number) FROM stdin;
1	2	1	2026-12-12 07:18:08.541119	700.00	Cash	Purchase	PAY-20261212071808-2
2	3	1	2026-12-12 18:11:29.282585	300.00	Cash	Renewal	PAY-20261212181129-3
3	4	1	2026-12-12 18:16:22.492714	2000.00	Cash	Renewal	PAY-20261212181622-4
4	5	1	2026-12-12 18:19:38.844108	300.00	Cash	Renewal	PAY-20261212181938-5
5	6	1	2026-12-12 18:57:43.134384	9600.00	Cash	Renewal	PAY-20261212185743-6
6	7	2	2026-12-12 19:07:39.736319	2000.00	Cash	Renewal	PAY-20261212190739-7
7	8	2	2026-12-12 19:12:54.653186	300.00	Cash	Renewal	PAY-20261212191254-8
8	9	2	2026-12-13 14:08:20.33697	9600.00	Cash	Renewal	PAY-20261213140820-9
9	10	2	2026-12-13 14:15:13.632644	300.00	Cash	Renewal	PAY-20261213141513-10
10	11	2	2026-12-13 14:25:21.870887	300.00	Cash	Purchase	PAY-20261213142521-11
11	12	2	2026-12-13 18:56:21.672424	700.00	Cash	Purchase	PAY-20261213185621-12
\.


--
-- Data for Name: staff; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.staff (staff_id, admin_id, first_name, last_name, username, email, password, account_status) FROM stdin;
2	1	Lance	Ondo	lance	lance@gym.local	$2y$10$pAA3TF7ZIH9IxxgPH/SqjeGaGTdV5bZXu7HDbERev/sYnzFTz4HCS	Active
1	1	Front	Desk	staff1	staff1@gym.local	$2y$10$RVMYwp4R/l9BsCllkJsa4e2hzh3EqYloJaUkwlEfTdmDCKzfrnZde	Active
4	1	Lance	Ondo	lance1	lance1@gym.local	$2y$10$ylHl994wIfv/6ZYGkgbmROXvwqTYs0S5WW2tMQjnO2oPjDotc7XVK	Active
\.


--
-- Name: activity_log_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.activity_log_log_id_seq', 73, true);


--
-- Name: admin_admin_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.admin_admin_id_seq', 1, true);


--
-- Name: attendance_attendance_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.attendance_attendance_id_seq', 1000014, true);


--
-- Name: ha_test_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ha_test_id_seq', 34, true);


--
-- Name: member_member_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.member_member_id_seq', 5, true);


--
-- Name: membership_membership_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.membership_membership_id_seq', 12, true);


--
-- Name: membership_plan_plan_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.membership_plan_plan_id_seq', 3, true);


--
-- Name: payment_transaction_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.payment_transaction_id_seq', 11, true);


--
-- Name: staff_staff_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.staff_staff_id_seq', 4, true);


--
-- Name: activity_log activity_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_log
    ADD CONSTRAINT activity_log_pkey PRIMARY KEY (log_id);


--
-- Name: admin admin_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin
    ADD CONSTRAINT admin_email_key UNIQUE (email);


--
-- Name: admin admin_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin
    ADD CONSTRAINT admin_pkey PRIMARY KEY (admin_id);


--
-- Name: admin admin_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin
    ADD CONSTRAINT admin_username_key UNIQUE (username);


--
-- Name: attendance attendance_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT attendance_pkey PRIMARY KEY (attendance_id);


--
-- Name: ha_test ha_test_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ha_test
    ADD CONSTRAINT ha_test_pkey PRIMARY KEY (id);


--
-- Name: member member_member_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_member_code_key UNIQUE (member_code);


--
-- Name: member member_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_pkey PRIMARY KEY (member_id);


--
-- Name: membership membership_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_pkey PRIMARY KEY (membership_id);


--
-- Name: membership_plan membership_plan_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership_plan
    ADD CONSTRAINT membership_plan_pkey PRIMARY KEY (plan_id);


--
-- Name: membership_plan membership_plan_plan_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership_plan
    ADD CONSTRAINT membership_plan_plan_name_key UNIQUE (plan_name);


--
-- Name: payment payment_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment
    ADD CONSTRAINT payment_pkey PRIMARY KEY (transaction_id);


--
-- Name: staff staff_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_email_key UNIQUE (email);


--
-- Name: staff staff_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_pkey PRIMARY KEY (staff_id);


--
-- Name: staff staff_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_username_key UNIQUE (username);


--
-- Name: idx_member_archived_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_archived_at ON public.member USING btree (archived_at) WHERE (archived_at IS NOT NULL);


--
-- Name: idx_member_code_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_code_trgm ON public.member USING gin (member_code public.gin_trgm_ops);


--
-- Name: idx_member_fullname_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_fullname_trgm ON public.member USING gin (((((first_name)::text || ' '::text) || (last_name)::text)) public.gin_trgm_ops);


--
-- Name: member trg_member_activity_log; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_member_activity_log AFTER INSERT OR DELETE OR UPDATE ON public.member FOR EACH ROW EXECUTE FUNCTION public.fn_log_member_activity();


--
-- Name: payment trg_payment_after_insert; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_payment_after_insert AFTER INSERT ON public.payment FOR EACH ROW EXECUTE FUNCTION public.fn_process_payment_triggers();


--
-- Name: activity_log activity_log_staff_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_log
    ADD CONSTRAINT activity_log_staff_id_fkey FOREIGN KEY (staff_id) REFERENCES public.staff(staff_id);


--
-- Name: attendance attendance_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT attendance_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


--
-- Name: member member_staff_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_staff_id_fkey FOREIGN KEY (staff_id) REFERENCES public.staff(staff_id);


--
-- Name: membership membership_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


--
-- Name: membership membership_plan_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES public.membership_plan(plan_id);


--
-- Name: payment payment_membership_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment
    ADD CONSTRAINT payment_membership_id_fkey FOREIGN KEY (membership_id) REFERENCES public.membership(membership_id);


--
-- Name: payment payment_staff_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment
    ADD CONSTRAINT payment_staff_id_fkey FOREIGN KEY (staff_id) REFERENCES public.staff(staff_id);


--
-- Name: staff staff_admin_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_admin_id_fkey FOREIGN KEY (admin_id) REFERENCES public.admin(admin_id);


--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: -
--

REVOKE USAGE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO gym_staff_role;


--
-- Name: FUNCTION fn_assert_active_staff(p_staff_id integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fn_assert_active_staff(p_staff_id integer) FROM PUBLIC;


--
-- Name: FUNCTION fn_close_stale_attendance(); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.fn_close_stale_attendance() TO gym_staff_role;


--
-- Name: FUNCTION fn_count_members(p_search character varying, p_archived boolean); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.fn_count_members(p_search character varying, p_archived boolean) TO gym_staff_role;


--
-- Name: FUNCTION fn_get_archived_members(); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.fn_get_archived_members() TO gym_staff_role;


--
-- Name: FUNCTION fn_get_member_list(p_search character varying); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.fn_get_member_list(p_search character varying) TO gym_staff_role;


--
-- Name: TABLE member; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT ON TABLE public.member TO gym_staff_role;


--
-- Name: FUNCTION fn_get_members(p_search character varying); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fn_get_members(p_search character varying) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fn_get_members(p_search character varying) TO gym_staff_role;


--
-- Name: TABLE membership_plan; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT ON TABLE public.membership_plan TO gym_staff_role;


--
-- Name: FUNCTION fn_get_plans(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fn_get_plans() FROM PUBLIC;
GRANT ALL ON FUNCTION public.fn_get_plans() TO gym_staff_role;


--
-- Name: FUNCTION fn_log_member_activity(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fn_log_member_activity() FROM PUBLIC;


--
-- Name: FUNCTION fn_process_payment_triggers(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fn_process_payment_triggers() FROM PUBLIC;


--
-- Name: FUNCTION fn_search_archived_members(p_search character varying, p_limit integer, p_offset integer); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.fn_search_archived_members(p_search character varying, p_limit integer, p_offset integer) TO gym_staff_role;


--
-- Name: FUNCTION fn_search_members(p_search character varying, p_limit integer, p_offset integer); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON FUNCTION public.fn_search_members(p_search character varying, p_limit integer, p_offset integer) TO gym_staff_role;


--
-- Name: PROCEDURE sp_archive_member(IN p_member_id integer, IN p_staff_id integer); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON PROCEDURE public.sp_archive_member(IN p_member_id integer, IN p_staff_id integer) TO gym_staff_role;


--
-- Name: PROCEDURE sp_check_in(IN p_member_id integer); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON PROCEDURE public.sp_check_in(IN p_member_id integer) TO gym_staff_role;


--
-- Name: PROCEDURE sp_check_out(IN p_member_id integer); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON PROCEDURE public.sp_check_out(IN p_member_id integer) TO gym_staff_role;


--
-- Name: PROCEDURE sp_create_member(IN p_staff_id integer, IN p_member_code character varying, IN p_first_name character varying, IN p_last_name character varying, IN p_contact_number character varying, IN p_email character varying, IN p_street character varying, IN p_region character varying, IN p_province character varying, IN p_city character varying, IN p_barangay character varying, IN p_photo_path character varying); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON PROCEDURE public.sp_create_member(IN p_staff_id integer, IN p_member_code character varying, IN p_first_name character varying, IN p_last_name character varying, IN p_contact_number character varying, IN p_email character varying, IN p_street character varying, IN p_region character varying, IN p_province character varying, IN p_city character varying, IN p_barangay character varying, IN p_photo_path character varying) TO gym_staff_role;


--
-- Name: PROCEDURE sp_delete_member(IN p_member_id integer, IN p_staff_id integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON PROCEDURE public.sp_delete_member(IN p_member_id integer, IN p_staff_id integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE public.sp_delete_member(IN p_member_id integer, IN p_staff_id integer) TO gym_staff_role;


--
-- Name: PROCEDURE sp_record_payment(IN p_member_id integer, IN p_staff_id integer, IN p_plan_name character varying, IN p_payment_method character varying); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON PROCEDURE public.sp_record_payment(IN p_member_id integer, IN p_staff_id integer, IN p_plan_name character varying, IN p_payment_method character varying) TO gym_staff_role;


--
-- Name: PROCEDURE sp_restore_member(IN p_member_id integer, IN p_staff_id integer); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON PROCEDURE public.sp_restore_member(IN p_member_id integer, IN p_staff_id integer) TO gym_staff_role;


--
-- Name: PROCEDURE sp_update_member(IN p_member_id integer, IN p_staff_id integer, IN p_first_name character varying, IN p_last_name character varying, IN p_contact_number character varying, IN p_email character varying, IN p_street character varying, IN p_region character varying, IN p_province character varying, IN p_city character varying, IN p_barangay character varying, IN p_photo_path character varying); Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON PROCEDURE public.sp_update_member(IN p_member_id integer, IN p_staff_id integer, IN p_first_name character varying, IN p_last_name character varying, IN p_contact_number character varying, IN p_email character varying, IN p_street character varying, IN p_region character varying, IN p_province character varying, IN p_city character varying, IN p_barangay character varying, IN p_photo_path character varying) TO gym_staff_role;


--
-- Name: TABLE activity_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT ON TABLE public.activity_log TO gym_staff_role;


--
-- Name: SEQUENCE activity_log_log_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.activity_log_log_id_seq TO gym_staff_role;


--
-- Name: SEQUENCE admin_admin_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.admin_admin_id_seq TO gym_staff_role;


--
-- Name: TABLE attendance; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT ON TABLE public.attendance TO gym_staff_role;


--
-- Name: SEQUENCE attendance_attendance_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.attendance_attendance_id_seq TO gym_staff_role;


--
-- Name: SEQUENCE member_member_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.member_member_id_seq TO gym_staff_role;


--
-- Name: TABLE membership; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT ON TABLE public.membership TO gym_staff_role;


--
-- Name: SEQUENCE membership_membership_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.membership_membership_id_seq TO gym_staff_role;


--
-- Name: SEQUENCE membership_plan_plan_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.membership_plan_plan_id_seq TO gym_staff_role;


--
-- Name: TABLE payment; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT ON TABLE public.payment TO gym_staff_role;


--
-- Name: SEQUENCE payment_transaction_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.payment_transaction_id_seq TO gym_staff_role;


--
-- Name: SEQUENCE staff_staff_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,USAGE ON SEQUENCE public.staff_staff_id_seq TO gym_staff_role;


--
-- PostgreSQL database dump complete
--

\unrestrict RpCjFWYODMpDu0cQga9lSOztPNigNYlufv4D53bMWzJ89jga9glvtmQFYHFc9tr

