CREATE TABLE stg_users_raw (
    import_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    raw_json     CLOB,
    created_at   TIMESTAMP DEFAULT SYSTIMESTAMP,
    status       VARCHAR2(20) DEFAULT 'PENDING'
);

CREATE TABLE rejected_rows (
    reject_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    import_id    NUMBER,
    error_reason VARCHAR2(255),
    raw_payload  CLOB,
    rejected_at  TIMESTAMP DEFAULT SYSTIMESTAMP
);

CREATE TABLE dw_users (
    user_id      NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    external_uuid VARCHAR2(64),
    first_name   VARCHAR2(100),
    last_name    VARCHAR2(100),
    email        VARCHAR2(255),
    country      VARCHAR2(100),
    city         VARCHAR2(100),
    age          NUMBER,
    registration_date TIMESTAMP,
    loaded_at    TIMESTAMP DEFAULT SYSTIMESTAMP,
    valid_from   TIMESTAMP DEFAULT SYSTIMESTAMP,
    valid_to     TIMESTAMP,
    is_current   VARCHAR2(1) DEFAULT 'Y' CHECK (is_current IN ('Y', 'N'))
);
