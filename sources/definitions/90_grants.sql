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

-- 20_SILVER Data Vault schemas: dbt builds stage, hubs, links and satellites here
GRANT USAGE, CREATE TABLE, CREATE VIEW ON SCHEMA "20_SILVER".STAGE     TO ROLE TECH_ROLE__DBT;
GRANT USAGE, CREATE TABLE, CREATE VIEW ON SCHEMA "20_SILVER".RAW_VAULT TO ROLE TECH_ROLE__DBT;
GRANT USAGE, CREATE TABLE, CREATE VIEW ON SCHEMA "20_SILVER".BUSINESS_VAULT TO ROLE TECH_ROLE__DBT;
GRANT USAGE, CREATE TABLE, CREATE VIEW ON SCHEMA "20_SILVER".DM_PREP        TO ROLE TECH_ROLE__DBT;

-- 30_GOLD: data_mart views
GRANT USAGE, CREATE TABLE, CREATE VIEW ON SCHEMA "30_GOLD".DATA_MARTS TO ROLE TECH_ROLE__DBT;

-- 30_GOLD.SEMANTIC_LAYER: semantic views (dbt_semantic_view) and Cortex Agents
GRANT USAGE, CREATE SEMANTIC VIEW, CREATE AGENT, CREATE VIEW
  ON SCHEMA "30_GOLD".SEMANTIC_LAYER TO ROLE TECH_ROLE__DBT;
