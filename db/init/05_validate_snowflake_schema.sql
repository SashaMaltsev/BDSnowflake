SELECT 'mock_data' AS table_name, COUNT(*) AS rows_count FROM mock_data
UNION ALL
SELECT 'snowflake.fact_sales', COUNT(*) FROM snowflake.fact_sales
UNION ALL
SELECT 'snowflake.dim_customer', COUNT(*) FROM snowflake.dim_customer
UNION ALL
SELECT 'snowflake.dim_seller', COUNT(*) FROM snowflake.dim_seller
UNION ALL
SELECT 'snowflake.dim_product', COUNT(*) FROM snowflake.dim_product
UNION ALL
SELECT 'snowflake.dim_store', COUNT(*) FROM snowflake.dim_store
UNION ALL
SELECT 'snowflake.dim_supplier', COUNT(*) FROM snowflake.dim_supplier
ORDER BY table_name;
