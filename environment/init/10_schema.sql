-- Лабораторная работа 2. Схема магазина техники для задач DQL.
-- Скрипт пересоздает только схему lab_store.

BEGIN;

DROP SCHEMA IF EXISTS lab_store CASCADE;
CREATE SCHEMA lab_store;

CREATE TABLE lab_store.category (
    category_id bigint GENERATED ALWAYS AS IDENTITY,
    parent_category_id bigint,
    name text NOT NULL,
    slug text NOT NULL,
    CONSTRAINT pk_category PRIMARY KEY (category_id),
    CONSTRAINT uq_category_slug UNIQUE (slug),
    CONSTRAINT ck_category_not_self_parent
        CHECK (parent_category_id IS NULL OR parent_category_id <> category_id),
    CONSTRAINT fk_category_parent FOREIGN KEY (parent_category_id)
        REFERENCES lab_store.category (category_id)
        ON DELETE RESTRICT
);

CREATE TABLE lab_store.manufacturer (
    manufacturer_id bigint GENERATED ALWAYS AS IDENTITY,
    name text NOT NULL,
    country_code text,
    founded_year smallint,
    CONSTRAINT pk_manufacturer PRIMARY KEY (manufacturer_id),
    CONSTRAINT uq_manufacturer_name UNIQUE (name),
    CONSTRAINT ck_manufacturer_country_code
        CHECK (country_code IS NULL OR country_code ~ '^[A-Z]{2}$'),
    CONSTRAINT ck_manufacturer_founded_year
        CHECK (founded_year IS NULL OR founded_year BETWEEN 1800 AND 2100)
);

CREATE TABLE lab_store.product (
    product_id bigint GENERATED ALWAYS AS IDENTITY,
    sku text NOT NULL,
    model_name text NOT NULL,
    manufacturer_id bigint NOT NULL,
    category_id bigint NOT NULL,
    release_date date,
    list_price numeric(12, 2) NOT NULL,
    tags text[] NOT NULL DEFAULT '{}',
    specifications jsonb NOT NULL DEFAULT '{}'::jsonb,
    discontinued_at date,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT pk_product PRIMARY KEY (product_id),
    CONSTRAINT uq_product_sku UNIQUE (sku),
    CONSTRAINT ck_product_list_price CHECK (list_price >= 0),
    CONSTRAINT ck_product_tags_no_nulls CHECK (array_position(tags, NULL) IS NULL),
    CONSTRAINT ck_product_specifications_object
        CHECK (jsonb_typeof(specifications) = 'object'),
    CONSTRAINT ck_product_discontinued_after_release
        CHECK (
            discontinued_at IS NULL
            OR release_date IS NULL
            OR discontinued_at >= release_date
        ),
    CONSTRAINT fk_product_manufacturer FOREIGN KEY (manufacturer_id)
        REFERENCES lab_store.manufacturer (manufacturer_id),
    CONSTRAINT fk_product_category FOREIGN KEY (category_id)
        REFERENCES lab_store.category (category_id)
);

CREATE TABLE lab_store.warehouse (
    warehouse_id bigint GENERATED ALWAYS AS IDENTITY,
    name text NOT NULL,
    city text NOT NULL,
    opened_at date,
    service_regions text[] NOT NULL DEFAULT '{}',
    CONSTRAINT pk_warehouse PRIMARY KEY (warehouse_id),
    CONSTRAINT uq_warehouse_name UNIQUE (name),
    CONSTRAINT ck_warehouse_regions_no_nulls
        CHECK (array_position(service_regions, NULL) IS NULL)
);

CREATE TABLE lab_store.stock (
    product_id bigint NOT NULL,
    warehouse_id bigint NOT NULL,
    quantity integer NOT NULL DEFAULT 0,
    reserved_quantity integer NOT NULL DEFAULT 0,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT pk_stock PRIMARY KEY (product_id, warehouse_id),
    CONSTRAINT ck_stock_quantity CHECK (quantity >= 0),
    CONSTRAINT ck_stock_reserved_quantity
        CHECK (reserved_quantity >= 0 AND reserved_quantity <= quantity),
    CONSTRAINT fk_stock_product FOREIGN KEY (product_id)
        REFERENCES lab_store.product (product_id),
    CONSTRAINT fk_stock_warehouse FOREIGN KEY (warehouse_id)
        REFERENCES lab_store.warehouse (warehouse_id)
);

CREATE TABLE lab_store.supplier (
    supplier_id bigint GENERATED ALWAYS AS IDENTITY,
    name text NOT NULL,
    country_code text,
    rating numeric(3, 2),
    CONSTRAINT pk_supplier PRIMARY KEY (supplier_id),
    CONSTRAINT uq_supplier_name UNIQUE (name),
    CONSTRAINT ck_supplier_country_code
        CHECK (country_code IS NULL OR country_code ~ '^[A-Z]{2}$'),
    CONSTRAINT ck_supplier_rating
        CHECK (rating IS NULL OR rating BETWEEN 0 AND 5)
);

CREATE TABLE lab_store.supplier_offer (
    supplier_offer_id bigint GENERATED ALWAYS AS IDENTITY,
    supplier_id bigint NOT NULL,
    product_id bigint NOT NULL,
    offer_price numeric(12, 2) NOT NULL,
    available_quantity integer NOT NULL,
    delivery_days integer,
    recorded_at timestamptz NOT NULL,
    CONSTRAINT pk_supplier_offer PRIMARY KEY (supplier_offer_id),
    CONSTRAINT uq_supplier_offer_snapshot
        UNIQUE (supplier_id, product_id, recorded_at),
    CONSTRAINT ck_supplier_offer_price CHECK (offer_price >= 0),
    CONSTRAINT ck_supplier_offer_quantity CHECK (available_quantity >= 0),
    CONSTRAINT ck_supplier_offer_delivery_days
        CHECK (delivery_days IS NULL OR delivery_days >= 0),
    CONSTRAINT fk_supplier_offer_supplier FOREIGN KEY (supplier_id)
        REFERENCES lab_store.supplier (supplier_id),
    CONSTRAINT fk_supplier_offer_product FOREIGN KEY (product_id)
        REFERENCES lab_store.product (product_id)
);

CREATE TABLE lab_store.customer (
    customer_id bigint GENERATED ALWAYS AS IDENTITY,
    full_name text NOT NULL,
    email text NOT NULL,
    registered_at timestamptz NOT NULL DEFAULT current_timestamp,
    preferences jsonb NOT NULL DEFAULT '{}'::jsonb,
    CONSTRAINT pk_customer PRIMARY KEY (customer_id),
    CONSTRAINT uq_customer_email UNIQUE (email),
    CONSTRAINT ck_customer_preferences_object
        CHECK (jsonb_typeof(preferences) = 'object')
);

CREATE TABLE lab_store.customer_order (
    order_id bigint GENERATED ALWAYS AS IDENTITY,
    customer_id bigint NOT NULL,
    warehouse_id bigint,
    ordered_at timestamptz NOT NULL,
    status text NOT NULL,
    delivery_address jsonb,
    CONSTRAINT pk_customer_order PRIMARY KEY (order_id),
    CONSTRAINT ck_customer_order_status
        CHECK (status IN ('new', 'paid', 'shipped', 'completed', 'cancelled')),
    CONSTRAINT ck_customer_order_delivery_address
        CHECK (
            delivery_address IS NULL
            OR jsonb_typeof(delivery_address) = 'object'
        ),
    CONSTRAINT fk_customer_order_customer FOREIGN KEY (customer_id)
        REFERENCES lab_store.customer (customer_id),
    CONSTRAINT fk_customer_order_warehouse FOREIGN KEY (warehouse_id)
        REFERENCES lab_store.warehouse (warehouse_id)
);

CREATE TABLE lab_store.order_item (
    order_id bigint NOT NULL,
    line_no smallint NOT NULL,
    product_id bigint NOT NULL,
    quantity integer NOT NULL,
    unit_price numeric(12, 2) NOT NULL,
    discount_percent numeric(5, 2) NOT NULL DEFAULT 0,
    CONSTRAINT pk_order_item PRIMARY KEY (order_id, line_no),
    CONSTRAINT ck_order_item_line_no CHECK (line_no > 0),
    CONSTRAINT ck_order_item_quantity CHECK (quantity > 0),
    CONSTRAINT ck_order_item_unit_price CHECK (unit_price >= 0),
    CONSTRAINT ck_order_item_discount
        CHECK (discount_percent BETWEEN 0 AND 100),
    CONSTRAINT fk_order_item_order FOREIGN KEY (order_id)
        REFERENCES lab_store.customer_order (order_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_order_item_product FOREIGN KEY (product_id)
        REFERENCES lab_store.product (product_id)
);

CREATE TABLE lab_store.price_history (
    price_history_id bigint GENERATED ALWAYS AS IDENTITY,
    product_id bigint NOT NULL,
    price numeric(12, 2) NOT NULL,
    changed_at timestamptz NOT NULL,
    reason text,
    CONSTRAINT pk_price_history PRIMARY KEY (price_history_id),
    CONSTRAINT uq_price_history_product_time UNIQUE (product_id, changed_at),
    CONSTRAINT ck_price_history_price CHECK (price >= 0),
    CONSTRAINT fk_price_history_product FOREIGN KEY (product_id)
        REFERENCES lab_store.product (product_id)
        ON DELETE CASCADE
);

COMMENT ON SCHEMA lab_store IS
    'Схема лабораторной работы 2: DQL, рекурсивные CTE, окна, LATERAL, массивы, JSON и функции';
COMMENT ON TABLE lab_store.category IS
    'Дерево категорий; parent_category_id задает непосредственного родителя';
COMMENT ON COLUMN lab_store.product.tags IS
    'Метки товара для задач с массивами';
COMMENT ON COLUMN lab_store.product.specifications IS
    'Типозависимые характеристики товара в формате JSON-объекта';
COMMENT ON COLUMN lab_store.customer.preferences IS
    'Предпочтения клиента в формате JSON-объекта';
COMMENT ON TABLE lab_store.supplier_offer IS
    'Снимки предложений поставщиков; актуальное предложение определяется запросом';
COMMENT ON TABLE lab_store.price_history IS
    'История изменения розничной цены товара';
COMMENT ON COLUMN lab_store.order_item.unit_price IS
    'Цена одной единицы товара, зафиксированная в момент заказа';

COMMIT;
