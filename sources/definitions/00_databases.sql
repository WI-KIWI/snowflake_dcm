-- Medallion layers. Names start with a digit, so they MUST be double-quoted
-- (and are therefore case-sensitive) everywhere they are referenced.
DEFINE DATABASE "10_BRONZE" COMMENT = 'Bronze layer: raw / landed data';
DEFINE DATABASE "20_SILVER" COMMENT = 'Silver layer: cleansed / conformed data';
DEFINE DATABASE "30_GOLD"   COMMENT = 'Gold layer: business-ready data';
