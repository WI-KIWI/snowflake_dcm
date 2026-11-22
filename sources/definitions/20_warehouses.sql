-- Compute for dbt runs (Gen1 standard warehouse, same as DCM_WH)
DEFINE WAREHOUSE DBT_WH
  WITH
    warehouse_type      = 'STANDARD'
    generation          = '1'
    warehouse_size      = 'XSMALL'
    auto_suspend        = 60
    auto_resume         = TRUE
    initially_suspended = TRUE
    comment             = 'Warehouse for dbt runs (TECH_ROLE__DBT)';
