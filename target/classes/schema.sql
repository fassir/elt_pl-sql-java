-- DDL for Staging and Target Tables

-- 1. Staging Table: Designed for fast insertion of raw JSON blobs.
CREATE TABLE stg_users_raw (
    import_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    raw_json     CLOB,
    created_at   TIMESTAMP DEFAULT BY DEFAULT ON NULL SYSTIMESTAMP,
    status       VARCHAR2(20) DEFAULT 'PENDING' -- PENDING, PROCESSED, ERROR
);

-- 2. Target Table: Dimensions/Facts for Users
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
    -- SCD Type 2 Columns
    valid_from   TIMESTAMP DEFAULT SYSTIMESTAMP,
    valid_to     TIMESTAMP,
    is_current   VARCHAR2(1) DEFAULT 'Y' CHECK (is_current IN ('Y', 'N'))
)
PARTITION BY RANGE (registration_date) (
    PARTITION p_legacy VALUES LESS THAN (TIMESTAMP '2020-01-01 00:00:00'),
    PARTITION p_2020   VALUES LESS THAN (TIMESTAMP '2021-01-01 00:00:00'),
    PARTITION p_2021   VALUES LESS THAN (TIMESTAMP '2022-01-01 00:00:00'),
    PARTITION p_2022   VALUES LESS THAN (TIMESTAMP '2023-01-01 00:00:00'),
    PARTITION p_2023   VALUES LESS THAN (TIMESTAMP '2024-01-01 00:00:00'),
    PARTITION p_2024   VALUES LESS THAN (TIMESTAMP '2025-01-01 00:00:00'),
    PARTITION p_future VALUES LESS THAN (MAXVALUE)
)
COMPRESS FOR OLTP; -- Enables Advanced Row Compression

-- Index for indempotency checks (active records only)
CREATE UNIQUE INDEX idx_dw_users_active ON dw_users(CASE WHEN is_current = 'Y' THEN external_uuid END);

-- 3. Rejected Rows (Data Quality Quarantine)
CREATE TABLE rejected_rows (
    reject_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    import_id    NUMBER,
    error_reason VARCHAR2(255),
    raw_payload  CLOB,
    rejected_at  TIMESTAMP DEFAULT SYSTIMESTAMP
);

-- 4. Materialized Views (Aggregations for BI/Dashboards)
-- Pre-calculates stats so Grafana doesn't kill the CPU
CREATE MATERIALIZED VIEW mv_users_summary
BUILD IMMEDIATE
REFRESH COMPLETE ON DEMAND
AS
SELECT 
    country,
    TRUNC(age, -1) as age_group, -- 20s, 30s, 40s...
    COUNT(*) as total_users,
    MIN(age) as min_age,
    MAX(age) as max_age,
    SYSTIMESTAMP as last_refreshed
FROM dw_users
WHERE is_current = 'Y'
GROUP BY country, TRUNC(age, -1);

-- 5. Security (Row Level Security / VPD)
-- Package to define the security policy function
CREATE OR REPLACE PACKAGE ctx_pkg AS
    FUNCTION filter_country(p_schema IN VARCHAR2, p_table IN VARCHAR2) RETURN VARCHAR2;
END;
/
CREATE OR REPLACE PACKAGE BODY ctx_pkg AS
    FUNCTION filter_country(p_schema IN VARCHAR2, p_table IN VARCHAR2) RETURN VARCHAR2 IS
        v_context_country VARCHAR2(100);
    BEGIN
        -- Get value from session context (simulated via CLIENT_INFO)
        -- In a real app, use a proper Context Application Namespace
        v_context_country := SYS_CONTEXT('USERENV', 'CLIENT_INFO');
        
        -- If no context set (e.g. admin or uninitialized), show ALL (return NULL)
        -- Or enforce strict security: IF v_context_country IS NULL THEN RETURN '1=0'; END IF;
        IF v_context_country IS NULL THEN
            RETURN NULL; 
        END IF;
        
        -- Return the predicate
        RETURN 'country = ''' || v_context_country || '''';
    END;
END;
/

-- Apply the policy to DW_USERS
BEGIN
    DBMS_RLS.ADD_POLICY (
        object_schema    => USER,
        object_name      => 'DW_USERS',
        policy_name      => 'filter_users_by_country',
        function_schema  => USER,
        policy_function  => 'ctx_pkg.filter_country',
        statement_types  => 'SELECT,UPDATE,DELETE', -- Insert usually not filtered
        update_check     => TRUE
    );
END;
/
