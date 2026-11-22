-- ---------------------------------------------------------------------
-- 10_BRONZE: raw / landed data
-- ---------------------------------------------------------------------
DEFINE SCHEMA "10_BRONZE".EXT_STG
  COMMENT = 'External stages / ingestion landing; pass-through views over source objects';

-- ---------------------------------------------------------------------
-- 20_SILVER: Data Vault 2.0 (built by dbt with datavault4dbt)
-- ---------------------------------------------------------------------
DEFINE SCHEMA "20_SILVER".STAGE
  COMMENT = 'Data Vault staging: hash keys, hash diffs, load metadata (ldts / rsrc)';

DEFINE SCHEMA "20_SILVER".RAW_VAULT
  COMMENT = 'Data Vault raw vault: hubs, links, non-historized links, satellites';

DEFINE SCHEMA "20_SILVER".BUSINESS_VAULT
  COMMENT = 'Data Vault business vault: business rules and computed satellites on top of the raw vault';

DEFINE SCHEMA "20_SILVER".DM_PREP
  COMMENT = 'Data mart preparation: star schema with business column names, materialized as tables (exposed by 30_GOLD.DATA_MARTS)';

-- ---------------------------------------------------------------------
-- 30_GOLD: information delivery
-- ---------------------------------------------------------------------
DEFINE SCHEMA "30_GOLD".DATA_MARTS
  COMMENT = 'Data marts for consumers: views over 20_SILVER.DM_PREP';

DEFINE SCHEMA "30_GOLD".SEMANTIC_LAYER
  COMMENT = 'Semantic views over DATA_MARTS and Cortex Agents that answer questions with them';
