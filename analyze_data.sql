SET PAGESIZE 50;
SET LINESIZE 200;
COL error_reason FORMAT A50;

PROMPT === DATA QUALITY SUMMARY ===

SELECT 'VALID_USERS' as type, count(*) as total FROM dw_users
UNION ALL
SELECT 'REJECTED_ROWS' as type, count(*) as total FROM rejected_rows;

PROMPT
PROMPT === REJECTION REASONS ===

SELECT error_reason, count(*) as qty 
FROM rejected_rows 
GROUP BY error_reason 
ORDER BY qty DESC;

PROMPT
PROMPT === SAMPLE REJECTED DATA ===
SELECT reject_id, error_reason, DBMS_LOB.SUBSTR(raw_payload, 50, 1) as partial_json 
FROM rejected_rows 
FETCH FIRST 5 ROWS ONLY;
