DROP SCHEMA IF EXISTS snowflake CASCADE;
CREATE SCHEMA snowflake;

CREATE TABLE snowflake.dim_country (
  country_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  country_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_state (
  state_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  state_name text NOT NULL,
  country_key bigint REFERENCES snowflake.dim_country(country_key),
  UNIQUE NULLS NOT DISTINCT (state_name, country_key)
);

CREATE TABLE snowflake.dim_city (
  city_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  city_name text NOT NULL,
  state_key bigint REFERENCES snowflake.dim_state(state_key),
  country_key bigint REFERENCES snowflake.dim_country(country_key),
  UNIQUE NULLS NOT DISTINCT (city_name, state_key, country_key)
);

CREATE TABLE snowflake.dim_postal_code (
  postal_code_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  postal_code text NOT NULL,
  country_key bigint REFERENCES snowflake.dim_country(country_key),
  UNIQUE NULLS NOT DISTINCT (postal_code, country_key)
);

CREATE TABLE snowflake.dim_date (
  date_key date PRIMARY KEY,
  year smallint NOT NULL,
  quarter smallint NOT NULL,
  month smallint NOT NULL,
  day smallint NOT NULL
);

CREATE TABLE snowflake.dim_pet_type (
  pet_type_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pet_type_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_pet_breed (
  pet_breed_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pet_breed_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_pet (
  pet_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pet_name text,
  pet_type_key bigint REFERENCES snowflake.dim_pet_type(pet_type_key),
  pet_breed_key bigint REFERENCES snowflake.dim_pet_breed(pet_breed_key),
  UNIQUE NULLS NOT DISTINCT (pet_name, pet_type_key, pet_breed_key)
);

CREATE TABLE snowflake.dim_customer (
  customer_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_customer_id bigint,
  source_hash text NOT NULL UNIQUE,
  first_name text,
  last_name text,
  age integer,
  email text,
  country_key bigint REFERENCES snowflake.dim_country(country_key),
  postal_code_key bigint REFERENCES snowflake.dim_postal_code(postal_code_key),
  pet_key bigint REFERENCES snowflake.dim_pet(pet_key)
);

CREATE TABLE snowflake.dim_seller (
  seller_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_seller_id bigint,
  source_hash text NOT NULL UNIQUE,
  first_name text,
  last_name text,
  email text,
  country_key bigint REFERENCES snowflake.dim_country(country_key),
  postal_code_key bigint REFERENCES snowflake.dim_postal_code(postal_code_key)
);

CREATE TABLE snowflake.dim_store (
  store_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_hash text NOT NULL UNIQUE,
  store_name text,
  store_location text,
  city_key bigint REFERENCES snowflake.dim_city(city_key),
  state_key bigint REFERENCES snowflake.dim_state(state_key),
  country_key bigint REFERENCES snowflake.dim_country(country_key),
  phone text,
  email text
);

CREATE TABLE snowflake.dim_supplier (
  supplier_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_hash text NOT NULL UNIQUE,
  supplier_name text,
  contact_name text,
  email text,
  phone text,
  address text,
  city_key bigint REFERENCES snowflake.dim_city(city_key),
  country_key bigint REFERENCES snowflake.dim_country(country_key)
);

CREATE TABLE snowflake.dim_product_category (
  product_category_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_category_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_pet_category (
  pet_category_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pet_category_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_product_brand (
  product_brand_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_brand_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_product_material (
  product_material_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_material_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_product_color (
  product_color_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_color_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_product_size (
  product_size_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_size_name text NOT NULL UNIQUE
);

CREATE TABLE snowflake.dim_product (
  product_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_product_id bigint,
  source_hash text NOT NULL UNIQUE,
  product_name text,
  product_category_key bigint REFERENCES snowflake.dim_product_category(product_category_key),
  pet_category_key bigint REFERENCES snowflake.dim_pet_category(pet_category_key),
  product_brand_key bigint REFERENCES snowflake.dim_product_brand(product_brand_key),
  product_material_key bigint REFERENCES snowflake.dim_product_material(product_material_key),
  product_color_key bigint REFERENCES snowflake.dim_product_color(product_color_key),
  product_size_key bigint REFERENCES snowflake.dim_product_size(product_size_key),
  supplier_key bigint REFERENCES snowflake.dim_supplier(supplier_key),
  list_price numeric(12, 2),
  source_product_quantity integer,
  product_weight numeric(10, 2),
  product_description text,
  product_rating numeric(3, 1),
  product_reviews integer,
  release_date date,
  expiry_date date
);

CREATE TABLE snowflake.fact_sales (
  sale_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_sale_id bigint,
  sale_date_key date REFERENCES snowflake.dim_date(date_key),
  customer_key bigint NOT NULL REFERENCES snowflake.dim_customer(customer_key),
  seller_key bigint NOT NULL REFERENCES snowflake.dim_seller(seller_key),
  product_key bigint NOT NULL REFERENCES snowflake.dim_product(product_key),
  store_key bigint NOT NULL REFERENCES snowflake.dim_store(store_key),
  sale_quantity integer,
  sale_total_price numeric(12, 2),
  unit_sale_price numeric(12, 2) GENERATED ALWAYS AS (
    CASE
      WHEN sale_quantity IS NULL OR sale_quantity = 0 OR sale_total_price IS NULL THEN NULL
      ELSE round(sale_total_price / sale_quantity, 2)
    END
  ) STORED
);

CREATE INDEX idx_fact_sales_date ON snowflake.fact_sales(sale_date_key);
CREATE INDEX idx_fact_sales_customer ON snowflake.fact_sales(customer_key);
CREATE INDEX idx_fact_sales_seller ON snowflake.fact_sales(seller_key);
CREATE INDEX idx_fact_sales_product ON snowflake.fact_sales(product_key);
CREATE INDEX idx_fact_sales_store ON snowflake.fact_sales(store_key);
