-- =====================================================================
-- TECH_ROLE__DBT privileges
-- dbt OWNS every schema/table/view it creates, so no FUTURE grants are
-- needed for its own objects (FUTURE / ON ALL grants are being deprecated in DCM).
-- =====================================================================

-- Warehouse
GRANT USAGE, OPERATE ON WAREHOUSE DBT_WH TO ROLE TECH_ROLE__DBT;

-- Databases: use them and let dbt create its own (custom) schemas
GRANT USAGE, CREATE SCHEMA ON DATABASE "10_BRONZE" TO ROLE TECH_ROLE__DBT;
GRANT USAGE, CREATE SCHEMA ON DATABASE "20_SILVER" TO ROLE TECH_ROLE__DBT;
GRANT USAGE, CREATE SCHEMA ON DATABASE "30_GOLD"   TO ROLE TECH_ROLE__DBT;

-- DCM-managed schema 10_BRONZE.EXT_STG: dbt sources + ingestion objects
GRANT USAGE,
      CREATE TABLE,
      CREATE VIEW,
      CREATE EXTERNAL TABLE,
      CREATE STAGE,
      CREATE FILE FORMAT
  ON SCHEMA "10_BRONZE".EXT_STG TO ROLE TECH_ROLE__DBT;
