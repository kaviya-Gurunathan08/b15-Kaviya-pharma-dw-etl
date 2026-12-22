USE commercial_pharma_scd2;
-- =====================================================
-- D-1: Row Count Audit
-- Expected: 13 total, 10 active, 2 expired, 1 unknown
-- =====================================================
SELECT COUNT(*) AS total_rows,
   SUM(
      CASE
         WHEN is_current = 1
         AND hcp_id <> 'UNKNOWN' THEN 1
         ELSE 0
      END
   ) AS active_hcp_rows,
   SUM(
      CASE
         WHEN is_current = 0 THEN 1
         ELSE 0
      END
   ) AS expired_hcp_rows,
   SUM(
      CASE
         WHEN hcp_sk = -1 THEN 1
         ELSE 0
      END
   ) AS unknown_rows
FROM Dim_HCP;
-- =====================================================
-- D-2: Territory and Current-State Distribution
-- =====================================================
SELECT hcp_id,
   territory_code,
   tier,
   is_current,
   COUNT(*) AS row_count
FROM Dim_HCP
WHERE hcp_id IN ('HCP-001', 'HCP-003')
GROUP BY hcp_id,
   territory_code,
   tier,
   is_current
ORDER BY hcp_id,
   is_current;
-- =====================================================
-- D-3: Duplicate Active Natural Keys
-- Expected: Zero rows
-- =====================================================
SELECT hcp_id,
   COUNT(*) AS active_versions
FROM Dim_HCP
WHERE is_current = 1
   AND hcp_id <> 'UNKNOWN'
GROUP BY hcp_id
HAVING COUNT(*) > 1;
-- =====================================================
-- D-4: Data Cleansing Spot Check
-- =====================================================
SELECT hcp_id,
   full_name,
   specialty,
   clinic_city,
   territory_code,
   tier,
   email
FROM Dim_HCP
WHERE is_current = 1
   AND hcp_id IN (
      'HCP-001',
      'HCP-002',
      'HCP-004',
      'HCP-008',
      'HCP-010'
   )
ORDER BY hcp_id;
-- =====================================================
-- D-5: Mandatory Field and Format Validation
-- Expected: Zero rows
-- =====================================================
SELECT hcp_id,
   hcp_sk
FROM Dim_HCP
WHERE hcp_id IS NULL
   OR npi IS NULL
   OR full_name IS NULL
   OR specialty IS NULL
   OR clinic_city IS NULL
   OR territory_code IS NULL
   OR tier IS NULL
   OR email IS NULL
   OR eff_start_date IS NULL
   OR eff_end_date IS NULL
   OR email NOT LIKE '%_@_%._%'
   OR LENGTH(TRIM(hcp_id)) = 0;
-- =====================================================
-- Additional Check: Incremental Watermark
-- Expected: 2026-12-06 14:00:00
-- =====================================================
SELECT *
FROM control_table
WHERE table_id = 'Dim_HCP';
-- =====================================================
-- Additional Check: SCD2 Effective Date Consistency
-- Expected: Zero rows
-- =====================================================
SELECT hcp_id,
   hcp_sk,
   is_current,
   eff_start_date,
   eff_end_date
FROM Dim_HCP
WHERE (
      is_current = 1
      AND eff_end_date <> '9999-12-31 23:59:59'
   )
   OR (
      is_current = 0
      AND eff_end_date = '9999-12-31 23:59:59'
   )
   OR eff_start_date > eff_end_date;