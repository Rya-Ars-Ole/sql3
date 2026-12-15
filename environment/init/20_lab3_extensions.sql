\set ON_ERROR_STOP on

CREATE SCHEMA lab_admin;

CREATE TABLE lab_store.reservation (
    reservation_id bigint GENERATED ALWAYS AS IDENTITY,
    product_id bigint NOT NULL,
    warehouse_id bigint NOT NULL,
    quantity integer NOT NULL,
    actor text NOT NULL,
    status text NOT NULL DEFAULT 'active',
    created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT pk_reservation PRIMARY KEY (reservation_id),
    CONSTRAINT ck_reservation_quantity CHECK (quantity > 0),
    CONSTRAINT ck_reservation_status
        CHECK (status IN ('active', 'cancelled', 'completed')),
    CONSTRAINT fk_reservation_stock
        FOREIGN KEY (product_id, warehouse_id)
        REFERENCES lab_store.stock (product_id, warehouse_id)
);

CREATE TABLE lab_store.processing_job (
    job_id bigint GENERATED ALWAYS AS IDENTITY,
    order_id bigint NOT NULL,
    status text NOT NULL DEFAULT 'new',
    priority smallint NOT NULL DEFAULT 0,
    worker_name text,
    created_at timestamptz NOT NULL,
    started_at timestamptz,
    finished_at timestamptz,
    CONSTRAINT pk_processing_job PRIMARY KEY (job_id),
    CONSTRAINT uq_processing_job_order UNIQUE (order_id),
    CONSTRAINT ck_processing_job_status
        CHECK (status IN ('new', 'retry', 'processing', 'done')),
    CONSTRAINT ck_processing_job_worker CHECK (
        (status IN ('new', 'retry') AND worker_name IS NULL AND started_at IS NULL)
        OR
        (status IN ('processing', 'done') AND worker_name IS NOT NULL AND started_at IS NOT NULL)
    ),
    CONSTRAINT fk_processing_job_order FOREIGN KEY (order_id)
        REFERENCES lab_store.customer_order (order_id)
        ON DELETE CASCADE
);

CREATE TABLE lab_store.payment (
    payment_id bigint GENERATED ALWAYS AS IDENTITY,
    order_id bigint NOT NULL,
    amount numeric(12, 2) NOT NULL,
    status text NOT NULL DEFAULT 'confirmed',
    external_reference text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT pk_payment PRIMARY KEY (payment_id),
    CONSTRAINT uq_payment_external_reference UNIQUE (external_reference),
    CONSTRAINT ck_payment_amount CHECK (amount > 0),
    CONSTRAINT ck_payment_status
        CHECK (status IN ('confirmed', 'cancelled', 'refunded')),
    CONSTRAINT fk_payment_order FOREIGN KEY (order_id)
        REFERENCES lab_store.customer_order (order_id)
        ON DELETE CASCADE
);

CREATE TABLE lab_admin.dataset_metadata (
    singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton),
    profile text NOT NULL,
    scale integer NOT NULL,
    seed integer NOT NULL,
    generated_at timestamptz NOT NULL DEFAULT clock_timestamp()
);

COMMENT ON TABLE lab_store.processing_job IS
    'Очередь для конкурентного получения пачек через SKIP LOCKED';
COMMENT ON TABLE lab_store.payment IS
    'Платежи для проверки составного инварианта по сумме заказа';
