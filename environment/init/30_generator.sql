\set ON_ERROR_STOP on

CREATE OR REPLACE PROCEDURE lab_admin.generate_data(
    p_profile text,
    p_scale integer DEFAULT 1,
    p_seed integer DEFAULT 20261201
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_products integer;
    v_customers integer;
    v_orders integer;
BEGIN
    IF p_profile NOT IN ('uniform', 'skewed', 'correlated') THEN
        RAISE EXCEPTION 'Unknown profile: %', p_profile
            USING ERRCODE = '22023';
    END IF;

    IF p_scale NOT BETWEEN 1 AND 4 THEN
        RAISE EXCEPTION 'Scale must be between 1 and 4'
            USING ERRCODE = '22023';
    END IF;

    v_products := 50000 * p_scale;
    v_customers := 20000 * p_scale;
    v_orders := 200000 * p_scale;

    TRUNCATE TABLE
        lab_store.payment,
        lab_store.reservation,
        lab_store.processing_job,
        lab_store.price_history,
        lab_store.order_item,
        lab_store.customer_order,
        lab_store.customer,
        lab_store.supplier_offer,
        lab_store.supplier,
        lab_store.stock,
        lab_store.warehouse,
        lab_store.product,
        lab_store.manufacturer,
        lab_store.category
    RESTART IDENTITY CASCADE;

    -- Дерево из трёх корней и дочерних категорий.
    INSERT INTO lab_store.category (parent_category_id, name, slug)
    VALUES
        (NULL, 'Компьютеры', 'computers'),
        (NULL, 'Мобильные устройства', 'mobile'),
        (NULL, 'Аксессуары', 'accessories');

    INSERT INTO lab_store.category (parent_category_id, name, slug)
    SELECT
        1 + ((n - 1) % 3),
        'Категория ' || n,
        'category-' || lpad(n::text, 2, '0')
    FROM generate_series(4, 30) AS g(n);

    INSERT INTO lab_store.manufacturer
        (name, country_code, founded_year)
    SELECT
        'Производитель ' || n,
        (ARRAY['RU', 'CN', 'US', 'DE', 'JP'])[1 + ((n - 1) % 5)],
        1950 + ((n * 7) % 70)
    FROM generate_series(1, 20) AS g(n);

    INSERT INTO lab_store.warehouse
        (name, city, opened_at, service_regions)
    SELECT
        'Склад ' || n,
        'Город ' || (1 + ((n - 1) % 5)),
        date '2015-01-01' + n * 100,
        ARRAY['region-' || (1 + ((n - 1) % 5))]
    FROM generate_series(1, 10) AS g(n);

    INSERT INTO lab_store.supplier
        (name, country_code, rating)
    SELECT
        'Поставщик ' || n,
        (ARRAY['RU', 'CN', 'US', 'DE', 'JP'])[1 + ((n - 1) % 5)],
        (3 + ((n * 13) % 200) / 100.0)::numeric(3, 2)
    FROM generate_series(1, 50) AS g(n);

    INSERT INTO lab_store.product (
        sku,
        model_name,
        manufacturer_id,
        category_id,
        release_date,
        list_price,
        tags,
        specifications,
        discontinued_at,
        created_at
    )
    SELECT
        'SKU-' || lpad(n::text, 8, '0'),
        'Модель ' || n,
        CASE p_profile
            WHEN 'correlated' THEN
                CASE WHEN n % 20 = 0
                    THEN 1 + ((n * 11 + p_seed) % 20)
                    ELSE 1 + (((category_id - 4) % 20 + 20) % 20)
                END
            ELSE 1 + ((n * 11 + p_seed) % 20)
        END,
        category_id,
        date '2018-01-01' + ((n * 17) % 2500),
        CASE p_profile
            WHEN 'correlated' THEN
                (5000 + category_id * 7000 + ((n * 7919) % 20000))::numeric(12, 2)
            ELSE
                (1000 + ((n * 7919 + p_seed) % 250000))::numeric(12, 2)
        END,
        CASE WHEN n % 3 = 0
            THEN ARRAY['popular', 'tag-' || (n % 20)]
            ELSE ARRAY['tag-' || (n % 20)]
        END,
        jsonb_build_object(
            'memory_gb', 4 * (1 + (n % 16)),
            'color', (ARRAY['black', 'white', 'blue', 'silver'])[1 + (n % 4)]
        ),
        CASE WHEN n % 50 = 0 THEN date '2025-01-01' + (n % 300) ELSE NULL END,
        timestamptz '2024-01-01 00:00:00+07' + n * interval '5 minutes'
    FROM generate_series(1, v_products) AS g(n)
    CROSS JOIN LATERAL (
        SELECT CASE p_profile
            WHEN 'skewed' THEN
                CASE WHEN n % 10 < 7 THEN 4 ELSE 5 + ((n * 17) % 26) END
            ELSE 4 + ((n * 17 + p_seed) % 27)
        END AS category_id
    ) AS c;

    INSERT INTO lab_store.stock
        (product_id, warehouse_id, quantity, reserved_quantity, updated_at)
    SELECT
        p.product_id,
        w.warehouse_id,
        2 + ((p.product_id * 7 + w.warehouse_id * 13) % 80),
        0,
        timestamptz '2026-01-01 00:00:00+07'
    FROM lab_store.product AS p
    CROSS JOIN lab_store.warehouse AS w;

    INSERT INTO lab_store.customer
        (full_name, email, registered_at, preferences)
    SELECT
        'Покупатель ' || n,
        'customer' || lpad(n::text, 8, '0') || '@example.org',
        timestamptz '2022-01-01 00:00:00+07' + n * interval '30 minutes',
        jsonb_build_object('segment', 'segment-' || (n % 8))
    FROM generate_series(1, v_customers) AS g(n);

    INSERT INTO lab_store.customer_order
        (customer_id, warehouse_id, ordered_at, status, delivery_address)
    SELECT
        CASE p_profile
            WHEN 'skewed' THEN
                CASE WHEN n % 10 < 8 THEN 1 + (n % greatest(100, v_customers / 100))
                     ELSE 1 + ((n * 37 + p_seed) % v_customers)
                END
            ELSE 1 + ((n * 37 + p_seed) % v_customers)
        END,
        1 + ((n * 13) % 10),
        timestamptz '2025-01-01 00:00:00+07' + n * interval '2 minutes',
        CASE
            WHEN n % 100 < 3 THEN 'new'
            WHEN n % 100 < 10 THEN 'paid'
            WHEN n % 100 < 20 THEN 'shipped'
            WHEN n % 100 < 95 THEN 'completed'
            ELSE 'cancelled'
        END,
        jsonb_build_object('city', 'Город ' || (1 + (n % 5)))
    FROM generate_series(1, v_orders) AS g(n);

    INSERT INTO lab_store.order_item
        (order_id, line_no, product_id, quantity, unit_price, discount_percent)
    SELECT
        o.order_id,
        line_no,
        product_id,
        1 + ((o.order_id + line_no) % 3),
        p.list_price,
        ((o.order_id + line_no) % 4) * 5
    FROM lab_store.customer_order AS o
    CROSS JOIN LATERAL generate_series(1, 1 + (o.order_id % 4)::integer) AS x(line_no)
    CROSS JOIN LATERAL (
        SELECT CASE p_profile
            WHEN 'skewed' THEN
                CASE WHEN (o.order_id + line_no) % 10 < 8
                     THEN 1 + ((o.order_id * 17 + line_no) % greatest(100, v_products / 20))
                     ELSE 1 + ((o.order_id * 7919 + line_no * 97 + p_seed) % v_products)
                END
            ELSE 1 + ((o.order_id * 7919 + line_no * 97 + p_seed) % v_products)
        END AS product_id
    ) AS chosen
    JOIN lab_store.product AS p USING (product_id);

    INSERT INTO lab_store.processing_job
        (order_id, status, priority, worker_name, created_at, started_at, finished_at)
    SELECT
        order_id,
        CASE
            WHEN order_id % 100 < 2 THEN 'new'
            WHEN order_id % 100 < 3 THEN 'retry'
            ELSE 'done'
        END,
        (order_id % 5)::smallint,
        CASE WHEN order_id % 100 < 3 THEN NULL ELSE 'seed-worker' END,
        ordered_at,
        CASE WHEN order_id % 100 < 3 THEN NULL ELSE ordered_at + interval '1 minute' END,
        CASE WHEN order_id % 100 < 3 THEN NULL ELSE ordered_at + interval '2 minutes' END
    FROM lab_store.customer_order;

    INSERT INTO lab_store.price_history
        (product_id, price, changed_at, reason)
    SELECT
        p.product_id,
        round((p.list_price * (0.8 + step * 0.1))::numeric, 2),
        timestamptz '2025-01-01 00:00:00+07' + step * interval '90 days',
        'generated'
    FROM lab_store.product AS p
    CROSS JOIN generate_series(1, 3) AS s(step);

    INSERT INTO lab_store.supplier_offer
        (supplier_id, product_id, offer_price, available_quantity, delivery_days, recorded_at)
    SELECT
        1 + ((p.product_id * 7 + snapshot) % 50),
        p.product_id,
        round((p.list_price * (0.65 + snapshot * 0.03))::numeric, 2),
        10 + ((p.product_id + snapshot) % 200),
        1 + ((p.product_id + snapshot) % 14),
        timestamptz '2026-01-01 00:00:00+07' + snapshot * interval '1 day'
    FROM lab_store.product AS p
    CROSS JOIN generate_series(1, 2) AS s(snapshot);

    INSERT INTO lab_admin.dataset_metadata
        (singleton, profile, scale, seed, generated_at)
    VALUES (true, p_profile, p_scale, p_seed, clock_timestamp())
    ON CONFLICT (singleton) DO UPDATE
    SET profile = excluded.profile,
        scale = excluded.scale,
        seed = excluded.seed,
        generated_at = excluded.generated_at;

    ANALYZE lab_store.category;
    ANALYZE lab_store.manufacturer;
    ANALYZE lab_store.product;
    ANALYZE lab_store.stock;
    ANALYZE lab_store.customer;
    ANALYZE lab_store.customer_order;
    ANALYZE lab_store.order_item;
    ANALYZE lab_store.processing_job;
END;
$$;
