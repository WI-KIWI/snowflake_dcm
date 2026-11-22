-- Technical role used by the dbt project
DEFINE ROLE TECH_ROLE__DBT COMMENT = 'Technical role for dbt: builds models in 10_BRONZE / 20_SILVER / 30_GOLD';

-- Keep the role in the SYSADMIN hierarchy so admins can see what dbt creates
GRANT ROLE TECH_ROLE__DBT TO ROLE SYSADMIN;
