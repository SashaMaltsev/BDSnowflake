TRUNCATE TABLE
  snowflake.fact_sales,
  snowflake.dim_product,
  snowflake.dim_product_size,
  snowflake.dim_product_color,
  snowflake.dim_product_material,
  snowflake.dim_product_brand,
  snowflake.dim_pet_category,
  snowflake.dim_product_category,
  snowflake.dim_supplier,
  snowflake.dim_store,
  snowflake.dim_seller,
  snowflake.dim_customer,
  snowflake.dim_pet,
  snowflake.dim_pet_breed,
  snowflake.dim_pet_type,
  snowflake.dim_date,
  snowflake.dim_postal_code,
  snowflake.dim_city,
  snowflake.dim_state,
  snowflake.dim_country
RESTART IDENTITY CASCADE;

DROP VIEW IF EXISTS stg_mock_snowflake;

CREATE TEMP VIEW stg_mock_snowflake AS
WITH typed AS (
  SELECT
    id::bigint AS source_sale_id,
    sale_customer_id::bigint AS source_customer_id,
    sale_seller_id::bigint AS source_seller_id,
    sale_product_id::bigint AS source_product_id,
    customer_first_name,
    customer_last_name,
    customer_age::integer AS customer_age,
    customer_email,
    customer_country,
    customer_postal_code,
    customer_pet_type,
    customer_pet_name,
    customer_pet_breed,
    seller_first_name,
    seller_last_name,
    seller_email,
    seller_country,
    seller_postal_code,
    product_name,
    product_category,
    product_price::numeric(12, 2) AS product_price,
    product_quantity::integer AS product_quantity,
    to_date(sale_date, 'MM/DD/YYYY') AS sale_date,
    sale_quantity::integer AS sale_quantity,
    sale_total_price::numeric(12, 2) AS sale_total_price,
    store_name,
    store_location,
    store_city,
    store_state,
    store_country,
    store_phone,
    store_email,
    pet_category,
    product_weight::numeric(10, 2) AS product_weight,
    product_color,
    product_size,
    product_brand,
    product_material,
    product_description,
    product_rating::numeric(3, 1) AS product_rating,
    product_reviews::integer AS product_reviews,
    to_date(product_release_date, 'MM/DD/YYYY') AS product_release_date,
    to_date(product_expiry_date, 'MM/DD/YYYY') AS product_expiry_date,
    supplier_name,
    supplier_contact,
    supplier_email,
    supplier_phone,
    supplier_address,
    supplier_city,
    supplier_country
  FROM mock_data
)
SELECT
  typed.*,
  md5(concat_ws('|',
    'customer',
    source_customer_id,
    customer_first_name,
    customer_last_name,
    customer_age,
    customer_email,
    customer_country,
    customer_postal_code,
    customer_pet_type,
    customer_pet_name,
    customer_pet_breed
  )) AS customer_hash,
  md5(concat_ws('|',
    'seller',
    source_seller_id,
    seller_first_name,
    seller_last_name,
    seller_email,
    seller_country,
    seller_postal_code
  )) AS seller_hash,
  md5(concat_ws('|',
    'store',
    store_name,
    store_location,
    store_city,
    store_state,
    store_country,
    store_phone,
    store_email
  )) AS store_hash,
  md5(concat_ws('|',
    'supplier',
    supplier_name,
    supplier_contact,
    supplier_email,
    supplier_phone,
    supplier_address,
    supplier_city,
    supplier_country
  )) AS supplier_hash,
  md5(concat_ws('|',
    'product',
    source_product_id,
    product_name,
    product_category,
    product_price,
    product_quantity,
    pet_category,
    product_weight,
    product_color,
    product_size,
    product_brand,
    product_material,
    product_description,
    product_rating,
    product_reviews,
    product_release_date,
    product_expiry_date,
    supplier_name,
    supplier_contact,
    supplier_email,
    supplier_phone,
    supplier_address,
    supplier_city,
    supplier_country
  )) AS product_hash
FROM typed;

INSERT INTO snowflake.dim_country (country_name)
SELECT DISTINCT country_name
FROM stg_mock_snowflake
CROSS JOIN LATERAL (
  VALUES
    (customer_country),
    (seller_country),
    (store_country),
    (supplier_country)
) AS countries(country_name)
WHERE country_name IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_state (state_name, country_key)
SELECT DISTINCT s.store_state, c.country_key
FROM stg_mock_snowflake s
LEFT JOIN snowflake.dim_country c ON c.country_name = s.store_country
WHERE s.store_state IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_city (city_name, state_key, country_key)
SELECT DISTINCT city_name, state_key, country_key
FROM (
  SELECT s.store_city AS city_name, st.state_key, c.country_key
  FROM stg_mock_snowflake s
  LEFT JOIN snowflake.dim_country c ON c.country_name = s.store_country
  LEFT JOIN snowflake.dim_state st
    ON st.state_name = s.store_state
   AND st.country_key IS NOT DISTINCT FROM c.country_key
  WHERE s.store_city IS NOT NULL

  UNION

  SELECT s.supplier_city AS city_name, NULL::bigint AS state_key, c.country_key
  FROM stg_mock_snowflake s
  LEFT JOIN snowflake.dim_country c ON c.country_name = s.supplier_country
  WHERE s.supplier_city IS NOT NULL
) cities
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_postal_code (postal_code, country_key)
SELECT DISTINCT postal_code, country_key
FROM (
  SELECT s.customer_postal_code AS postal_code, c.country_key
  FROM stg_mock_snowflake s
  LEFT JOIN snowflake.dim_country c ON c.country_name = s.customer_country
  WHERE s.customer_postal_code IS NOT NULL

  UNION

  SELECT s.seller_postal_code AS postal_code, c.country_key
  FROM stg_mock_snowflake s
  LEFT JOIN snowflake.dim_country c ON c.country_name = s.seller_country
  WHERE s.seller_postal_code IS NOT NULL
) postal_codes
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_date (date_key, year, quarter, month, day)
SELECT DISTINCT
  sale_date,
  EXTRACT(YEAR FROM sale_date)::smallint,
  EXTRACT(QUARTER FROM sale_date)::smallint,
  EXTRACT(MONTH FROM sale_date)::smallint,
  EXTRACT(DAY FROM sale_date)::smallint
FROM stg_mock_snowflake
WHERE sale_date IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_pet_type (pet_type_name)
SELECT DISTINCT customer_pet_type
FROM stg_mock_snowflake
WHERE customer_pet_type IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_pet_breed (pet_breed_name)
SELECT DISTINCT customer_pet_breed
FROM stg_mock_snowflake
WHERE customer_pet_breed IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_pet (pet_name, pet_type_key, pet_breed_key)
SELECT DISTINCT s.customer_pet_name, pt.pet_type_key, pb.pet_breed_key
FROM stg_mock_snowflake s
LEFT JOIN snowflake.dim_pet_type pt ON pt.pet_type_name = s.customer_pet_type
LEFT JOIN snowflake.dim_pet_breed pb ON pb.pet_breed_name = s.customer_pet_breed
WHERE s.customer_pet_name IS NOT NULL
   OR pt.pet_type_key IS NOT NULL
   OR pb.pet_breed_key IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_product_category (product_category_name)
SELECT DISTINCT product_category
FROM stg_mock_snowflake
WHERE product_category IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_pet_category (pet_category_name)
SELECT DISTINCT pet_category
FROM stg_mock_snowflake
WHERE pet_category IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_product_brand (product_brand_name)
SELECT DISTINCT product_brand
FROM stg_mock_snowflake
WHERE product_brand IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_product_material (product_material_name)
SELECT DISTINCT product_material
FROM stg_mock_snowflake
WHERE product_material IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_product_color (product_color_name)
SELECT DISTINCT product_color
FROM stg_mock_snowflake
WHERE product_color IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_product_size (product_size_name)
SELECT DISTINCT product_size
FROM stg_mock_snowflake
WHERE product_size IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_supplier (
  source_hash,
  supplier_name,
  contact_name,
  email,
  phone,
  address,
  city_key,
  country_key
)
SELECT DISTINCT
  s.supplier_hash,
  s.supplier_name,
  s.supplier_contact,
  s.supplier_email,
  s.supplier_phone,
  s.supplier_address,
  city.city_key,
  country.country_key
FROM stg_mock_snowflake s
LEFT JOIN snowflake.dim_country country ON country.country_name = s.supplier_country
LEFT JOIN snowflake.dim_city city
  ON city.city_name = s.supplier_city
 AND city.state_key IS NULL
 AND city.country_key IS NOT DISTINCT FROM country.country_key
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_store (
  source_hash,
  store_name,
  store_location,
  city_key,
  state_key,
  country_key,
  phone,
  email
)
SELECT DISTINCT
  s.store_hash,
  s.store_name,
  s.store_location,
  city.city_key,
  state.state_key,
  country.country_key,
  s.store_phone,
  s.store_email
FROM stg_mock_snowflake s
LEFT JOIN snowflake.dim_country country ON country.country_name = s.store_country
LEFT JOIN snowflake.dim_state state
  ON state.state_name = s.store_state
 AND state.country_key IS NOT DISTINCT FROM country.country_key
LEFT JOIN snowflake.dim_city city
  ON city.city_name = s.store_city
 AND city.state_key IS NOT DISTINCT FROM state.state_key
 AND city.country_key IS NOT DISTINCT FROM country.country_key
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_customer (
  source_customer_id,
  source_hash,
  first_name,
  last_name,
  age,
  email,
  country_key,
  postal_code_key,
  pet_key
)
SELECT DISTINCT
  s.source_customer_id,
  s.customer_hash,
  s.customer_first_name,
  s.customer_last_name,
  s.customer_age,
  s.customer_email,
  country.country_key,
  postal.postal_code_key,
  pet.pet_key
FROM stg_mock_snowflake s
LEFT JOIN snowflake.dim_country country ON country.country_name = s.customer_country
LEFT JOIN snowflake.dim_postal_code postal
  ON postal.postal_code = s.customer_postal_code
 AND postal.country_key IS NOT DISTINCT FROM country.country_key
LEFT JOIN snowflake.dim_pet_type pt ON pt.pet_type_name = s.customer_pet_type
LEFT JOIN snowflake.dim_pet_breed pb ON pb.pet_breed_name = s.customer_pet_breed
LEFT JOIN snowflake.dim_pet pet
  ON pet.pet_name IS NOT DISTINCT FROM s.customer_pet_name
 AND pet.pet_type_key IS NOT DISTINCT FROM pt.pet_type_key
 AND pet.pet_breed_key IS NOT DISTINCT FROM pb.pet_breed_key
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_seller (
  source_seller_id,
  source_hash,
  first_name,
  last_name,
  email,
  country_key,
  postal_code_key
)
SELECT DISTINCT
  s.source_seller_id,
  s.seller_hash,
  s.seller_first_name,
  s.seller_last_name,
  s.seller_email,
  country.country_key,
  postal.postal_code_key
FROM stg_mock_snowflake s
LEFT JOIN snowflake.dim_country country ON country.country_name = s.seller_country
LEFT JOIN snowflake.dim_postal_code postal
  ON postal.postal_code = s.seller_postal_code
 AND postal.country_key IS NOT DISTINCT FROM country.country_key
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.dim_product (
  source_product_id,
  source_hash,
  product_name,
  product_category_key,
  pet_category_key,
  product_brand_key,
  product_material_key,
  product_color_key,
  product_size_key,
  supplier_key,
  list_price,
  source_product_quantity,
  product_weight,
  product_description,
  product_rating,
  product_reviews,
  release_date,
  expiry_date
)
SELECT DISTINCT
  s.source_product_id,
  s.product_hash,
  s.product_name,
  pc.product_category_key,
  petc.pet_category_key,
  brand.product_brand_key,
  material.product_material_key,
  color.product_color_key,
  size.product_size_key,
  supplier.supplier_key,
  s.product_price,
  s.product_quantity,
  s.product_weight,
  s.product_description,
  s.product_rating,
  s.product_reviews,
  s.product_release_date,
  s.product_expiry_date
FROM stg_mock_snowflake s
LEFT JOIN snowflake.dim_product_category pc ON pc.product_category_name = s.product_category
LEFT JOIN snowflake.dim_pet_category petc ON petc.pet_category_name = s.pet_category
LEFT JOIN snowflake.dim_product_brand brand ON brand.product_brand_name = s.product_brand
LEFT JOIN snowflake.dim_product_material material ON material.product_material_name = s.product_material
LEFT JOIN snowflake.dim_product_color color ON color.product_color_name = s.product_color
LEFT JOIN snowflake.dim_product_size size ON size.product_size_name = s.product_size
LEFT JOIN snowflake.dim_supplier supplier ON supplier.source_hash = s.supplier_hash
ON CONFLICT DO NOTHING;

INSERT INTO snowflake.fact_sales (
  source_sale_id,
  sale_date_key,
  customer_key,
  seller_key,
  product_key,
  store_key,
  sale_quantity,
  sale_total_price
)
SELECT
  s.source_sale_id,
  s.sale_date,
  customer.customer_key,
  seller.seller_key,
  product.product_key,
  store.store_key,
  s.sale_quantity,
  s.sale_total_price
FROM stg_mock_snowflake s
JOIN snowflake.dim_customer customer ON customer.source_hash = s.customer_hash
JOIN snowflake.dim_seller seller ON seller.source_hash = s.seller_hash
JOIN snowflake.dim_product product ON product.source_hash = s.product_hash
JOIN snowflake.dim_store store ON store.source_hash = s.store_hash;
