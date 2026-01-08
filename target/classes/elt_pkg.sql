-- PL/SQL Package for ELT Operations
CREATE OR REPLACE PACKAGE elt_pkg AS
    PROCEDURE process_staging_data(p_batch_size IN NUMBER DEFAULT 1000);
END elt_pkg;
/

CREATE OR REPLACE PACKAGE BODY elt_pkg AS

    PROCEDURE process_staging_data(p_batch_size IN NUMBER DEFAULT 1000) IS
    BEGIN
        -- Enable Parallel DML for this session to maximize CPU usage
        EXECUTE IMMEDIATE 'ALTER SESSION ENABLE PARALLEL DML';

        -- ELT Logic: Extract from JSON in STG, Transform, Load into DW
        -- Data Quality: Split into Valid (Merge) and Invalid (Insert Rejected)

        -- 1. Insert Invalid Rows (Data Quality Check)
        INSERT INTO rejected_rows (import_id, error_reason, raw_payload)
        SELECT 
            s.import_id,
            CASE 
                WHEN jt.uuid IS NULL THEN 'Missing UUID'
                WHEN jt.age <= 0 OR jt.age > 120 THEN 'Invalid Age: ' || jt.age
                WHEN jt.email NOT LIKE '%@%.%' THEN 'Invalid Email Format'
                ELSE 'Unknown Error'
            END as reason,
            s.raw_json
        FROM stg_users_raw s,
        JSON_TABLE(s.raw_json, '$.results[*]'
            COLUMNS (
                uuid    VARCHAR2(64) PATH '$.login.uuid',
                age     NUMBER       PATH '$.dob.age',
                email   VARCHAR2(255) PATH '$.email'
            )
        ) jt
        WHERE s.status = 'PENDING'
        AND (jt.uuid IS NULL OR (jt.age <= 0 OR jt.age > 120) OR jt.email NOT LIKE '%@%.%')
        FETCH FIRST p_batch_size ROWS ONLY;

        -- 2. SCD Type 2 Strategy (History Tracking)
        -- We cannot use a simple MERGE for SCD2 (split Update/Insert).
        -- We'll use a Global Temporary Table approach or direct Set-Based logic.
        
        -- A. UPDATE existing active rows that have changed -> Close them (is_current='N')
        UPDATE /*+ PARALLEL(d, 4) */ dw_users d
        SET 
            valid_to = SYSTIMESTAMP,
            is_current = 'N'
        WHERE is_current = 'Y'
        AND EXISTS (
             SELECT 1
             FROM stg_users_raw s,
             JSON_TABLE(s.raw_json, '$.results[*]'
                 COLUMNS (
                     uuid    VARCHAR2(64) PATH '$.login.uuid',
                     first   VARCHAR2(100) PATH '$.name.first',
                     last    VARCHAR2(100) PATH '$.name.last',
                     email   VARCHAR2(255) PATH '$.email',
                     country VARCHAR2(100) PATH '$.location.country'
                 )
             ) jt
             WHERE s.status = 'PENDING'
             AND jt.uuid = d.external_uuid
             -- Check for changes (Simple Hash diff or field compare)
             AND (
                 d.first_name <> jt.first OR 
                 d.last_name <> jt.last OR
                 d.country <> jt.country OR
                 d.email <> jt.email
             )
        );

        -- B. INSERT new versions (for those we just closed) OR completely new records
        INSERT /*+ PARALLEL(dw_users, 4) */ INTO dw_users (external_uuid, first_name, last_name, email, country, city, age, registration_date, valid_from, is_current)
        SELECT 
            jt.uuid,
            jt.first,
            jt.last,
            jt.email,
            jt.country,
            jt.city,
            jt.age,
            TO_TIMESTAMP_TZ(jt.date_reg, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"'),
            SYSTIMESTAMP,
            'Y'
        FROM stg_users_raw s,
        JSON_TABLE(s.raw_json, '$.results[*]'
            COLUMNS (
                uuid    VARCHAR2(64) PATH '$.login.uuid',
                first   VARCHAR2(100) PATH '$.name.first',
                last    VARCHAR2(100) PATH '$.name.last',
                email   VARCHAR2(255) PATH '$.email',
                country VARCHAR2(100) PATH '$.location.country',
                city    VARCHAR2(100) PATH '$.location.city',
                age     NUMBER       PATH '$.dob.age',
                date_reg VARCHAR2(50) PATH '$.dob.date'
            )
        ) jt
        WHERE s.status = 'PENDING'
        AND jt.uuid IS NOT NULL AND jt.age > 0 AND jt.age <= 120 AND jt.email LIKE '%@%.%'
        AND NOT EXISTS (
            SELECT 1 FROM dw_users d2 
            WHERE d2.external_uuid = jt.uuid 
            AND d2.is_current = 'Y'
        ); 
        -- Logic: If it exists in DW as Active, it means it didn't change (so we don't insert).
        -- If it doesn't exist as Active, it's either NEW or we just CLOSED it in Step A (so we insert new version).

        -- 3. Mark processed

        -- 3. Mark processed
        UPDATE stg_users_raw
        SET status = 'PROCESSED'
        WHERE status = 'PENDING'
        AND import_id IN (
             SELECT s.import_id 
             FROM stg_users_raw s
             WHERE s.status = 'PENDING'
             FETCH FIRST p_batch_size ROWS ONLY
        );
        
        -- 4. Refresh Aggregations (Materialized View)
        -- We do this after the commit to ensure data visibility
        COMMIT;
        
        BEGIN
            DBMS_MVIEW.REFRESH('mv_users_summary', 'C'); -- Complete refresh
        EXCEPTION
            WHEN OTHERS THEN
                -- Don't fail the batch just because dash refresh failed
                NULL; 
        END;
        
    END process_staging_data;

END elt_pkg;
/
