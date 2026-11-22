-- =====================================================================
-- One-time bootstrap for the DCM project on your Snowflake account
-- Run as ACCOUNTADMIN in a Snowsight worksheet BEFORE using the
-- [snowflake_trial_dcm] connection / snow dcm commands.
-- =====================================================================
USE ROLE ACCOUNTADMIN;

-- 1. Deployment role (owner of the DCM project and of every object it deploys)
CREATE ROLE IF NOT EXISTS TECH_ROLE__DCM COMMENT = 'DCM project owner / deployer';
GRANT ROLE TECH_ROLE__DCM TO ROLE SYSADMIN;                -- keep objects visible in the role hierarchy
GRANT CREATE DATABASE  ON ACCOUNT TO ROLE TECH_ROLE__DCM;   -- needed to deploy 10_BRONZE / 20_SILVER / 30_GOLD
GRANT CREATE WAREHOUSE ON ACCOUNT TO ROLE TECH_ROLE__DCM;   -- needed to deploy DBT_WH
GRANT CREATE ROLE      ON ACCOUNT TO ROLE TECH_ROLE__DCM;   -- needed to deploy TECH_ROLE__DBT

-- 2. Warehouse used by the CLI session
CREATE WAREHOUSE IF NOT EXISTS DCM_WH
  WAREHOUSE_TYPE      = 'STANDARD'
  GENERATION          = '1'                -- Gen1 standard warehouse
  WAREHOUSE_SIZE      = 'XSMALL'
  AUTO_SUSPEND        = 60
  AUTO_RESUME         = TRUE
  INITIALLY_SUSPENDED = TRUE;
GRANT USAGE, OPERATE ON WAREHOUSE DCM_WH TO ROLE TECH_ROLE__DCM;

-- 3. Home for the DCM project object (kept outside the managed databases)
CREATE DATABASE IF NOT EXISTS OPS_DB;
CREATE SCHEMA   IF NOT EXISTS OPS_DB.IAC;
GRANT USAGE ON DATABASE OPS_DB     TO ROLE TECH_ROLE__DCM;
GRANT USAGE ON SCHEMA   OPS_DB.IAC TO ROLE TECH_ROLE__DCM;
GRANT CREATE DCM PROJECT ON SCHEMA OPS_DB.IAC TO ROLE TECH_ROLE__DCM;

-- 4. Service user with key-pair auth (matches ~/.snowflake/connections.toml [snowflake_trial_dcm])
CREATE USER IF NOT EXISTS TECH_USER__DCM
  TYPE              = SERVICE
  DEFAULT_ROLE      = TECH_ROLE__DCM
  DEFAULT_WAREHOUSE = DCM_WH
  RSA_PUBLIC_KEY    = '<PASTE_PUBLIC_KEY_BODY_HERE>'  -- body of ~/.snowflake/keys/snowflake_trial_dcm_rsa_key.pub without BEGIN/END lines
  COMMENT           = 'DCM deployment service user';
GRANT ROLE TECH_ROLE__DCM TO USER TECH_USER__DCM;

-- Optional: let your own login use the role too
-- GRANT ROLE TECH_ROLE__DCM TO USER <your_trial_username>;
