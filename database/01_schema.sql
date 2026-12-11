CREATE TABLE admin (
    admin_id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name     VARCHAR(100) NOT NULL,
    last_name      VARCHAR(100) NOT NULL,
    username       VARCHAR(100) NOT NULL UNIQUE,
    email          VARCHAR(150) NOT NULL UNIQUE,
    password       VARCHAR(255) NOT NULL,
    account_status VARCHAR(20)  NOT NULL DEFAULT 'Active'
                   CHECK (account_status IN ('Active', 'Inactive'))
);

CREATE TABLE membership_plan (
    plan_id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plan_name     VARCHAR(100)   NOT NULL UNIQUE,
    duration_days INT            NOT NULL CHECK (duration_days > 0),
    price         NUMERIC(10, 2) NOT NULL CHECK (price >= 0)
);

CREATE TABLE staff (
    staff_id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    admin_id       INT          NOT NULL REFERENCES admin(admin_id),
    first_name     VARCHAR(100) NOT NULL,
    last_name      VARCHAR(100) NOT NULL,
    username       VARCHAR(100) NOT NULL UNIQUE,
    email          VARCHAR(150) NOT NULL UNIQUE,
    password       VARCHAR(255) NOT NULL,
    account_status VARCHAR(20)  NOT NULL DEFAULT 'Active'
                   CHECK (account_status IN ('Active', 'Inactive'))
);

CREATE TABLE activity_log (
    log_id        INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    staff_id      INT          NOT NULL REFERENCES staff(staff_id),
    activity_type VARCHAR(100) NOT NULL,
    description   TEXT         NOT NULL,
    logged_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE member (
    member_id         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    staff_id          INT          NOT NULL REFERENCES staff(staff_id),
    member_code       VARCHAR(50)  NOT NULL UNIQUE,
    first_name        VARCHAR(100) NOT NULL,
    last_name         VARCHAR(100) NOT NULL,
    contact_number    VARCHAR(30)  NOT NULL,
    email             VARCHAR(150) NOT NULL,
    address           TEXT         NOT NULL,
    registration_date DATE         NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE attendance (
    attendance_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    member_id     INT       NOT NULL REFERENCES member(member_id),
    check_in      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    check_out     TIMESTAMP NULL,
    CHECK (check_out IS NULL OR check_out >= check_in)
);

CREATE TABLE membership (
    membership_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    member_id       INT         NOT NULL REFERENCES member(member_id),
    plan_id         INT         NOT NULL REFERENCES membership_plan(plan_id),
    start_date      DATE        NOT NULL,
    expiration_date DATE        NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'Pending'
                    CHECK (status IN ('Pending', 'Active', 'Expired')),
    CHECK (expiration_date >= start_date)
);

CREATE TABLE payment (
    transaction_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    membership_id    INT            NOT NULL REFERENCES membership(membership_id),
    staff_id         INT            NOT NULL REFERENCES staff(staff_id),
    payment_datetime TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount           NUMERIC(10, 2) NOT NULL CHECK (amount >= 0),
    payment_method   VARCHAR(50)    NOT NULL,
    payment_type     VARCHAR(20)    NOT NULL CHECK (payment_type IN ('Purchase', 'Renewal')),
    reference_number VARCHAR(100)   NOT NULL
);