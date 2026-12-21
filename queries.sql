-- name: setup_1_load_raw
CREATE TABLE raw_sales AS
SELECT *
FROM read_csv(
    'data/restaurant_sales_data.csv',
    all_varchar = True
);


-- name: setup_2_typed
CREATE TABLE typed_sales AS
SELECT
    "Order ID" AS order_id,
    NULLIF(TRIM(Item), '') AS item,
    NULLIF(TRIM(Category), '') AS category,
    TRY_CAST("Price" AS DOUBLE) AS price,
    TRY_CAST("Quantity" AS INTEGER) AS quantity,
    TRY_CAST("Order Total" AS DOUBLE) AS order_total,
    NULLIF(TRIM("Payment Method"), '') AS payment_method,
    TRY_CAST("Order Date" AS DATE) AS order_date
FROM raw_sales;


-- name: setup_3_menu
CREATE TABLE menu AS
SELECT
    category,
    item,
    MODE(price) AS menu_price,
    COUNT(DISTINCT price) AS prices_seen
FROM typed_sales
WHERE item IS NOT NULL
AND price IS NOT NULL
GROUP BY category, item;


-- name: setup_4_filled
CREATE TABLE filled_sales AS

WITH unique_prices AS (
    SELECT
        menu_price,
        ANY_VALUE(item) AS item
    FROM menu
    GROUP BY menu_price
    HAVING COUNT(DISTINCT item) = 1
),

step1 AS (
    SELECT
        t.order_id,
        t.item,
        t.category,
        t.quantity,

        COALESCE(
            t.price,
            m.menu_price,
            t.order_total / NULLIF(t.quantity, 0)
        ) AS price,

        t.order_total,
        t.payment_method,
        t.order_date

    FROM typed_sales t
    LEFT JOIN menu m
        ON t.item = m.item
        AND t.category IS NOT DISTINCT FROM m.category
),

step2 AS (
    SELECT
        s.order_id,

        COALESCE(s.item, u.item) AS item,

        s.category,

        COALESCE(
            s.quantity,
            CAST(
                ROUND(s.order_total / NULLIF(s.price, 0))
                AS INTEGER
            )
        ) AS quantity,

        COALESCE(
            s.order_total,
            s.price * s.quantity
        ) AS order_total,

        COALESCE(
            s.payment_method,
            'Not recorded'
        ) AS payment_method,

        s.price,
        s.order_date

    FROM step1 s
    LEFT JOIN unique_prices u
        ON s.price = u.menu_price
)

SELECT * FROM step2;


-- name: setup_5_clean
CREATE TABLE clean_sales AS
SELECT *
FROM filled_sales
WHERE item IS NOT NULL
AND quantity IS NOT NULL
AND price IS NOT NULL
AND order_total IS NOT NULL
AND payment_method IS NOT NULL
AND order_date IS NOT NULL;


-- name: data_profiling
SELECT
    column_name,

    SUM(
        CASE WHEN TRIM(val) = ''
        THEN 1 ELSE 0 END
    ) AS blank_count,

    ROUND(
        SUM(CASE WHEN TRIM(val) = ''
            THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 1
    ) AS missing_pct

FROM (
    UNPIVOT (
        SELECT COALESCE(COLUMNS(*), '')
        FROM raw_sales
    )
    ON COLUMNS(*)
    INTO NAME column_name VALUE val
)

GROUP BY column_name
ORDER BY missing_pct DESC;


-- name: duplicate_ids
SELECT
    COUNT(*) AS rows,
    COUNT(DISTINCT "Order ID") AS unique_ids,
    COUNT(*) - COUNT(DISTINCT "Order ID") AS duplicate_ids
FROM raw_sales;


-- name: menu_price
SELECT
    item,
    category,
    menu_price,
    prices_seen
FROM menu
ORDER BY menu_price DESC;


-- name: cleaning_summary
WITH row_counts AS (
    SELECT
        (SELECT COUNT(*) FROM raw_sales) AS raw_rows,
        (SELECT COUNT(*) FROM clean_sales) AS clean_rows
)

SELECT
    raw_rows,
    clean_rows,
    raw_rows - clean_rows AS dropped_rows,
    ROUND(
        clean_rows * 100.0 / NULLIF(raw_rows, 0), 1
    ) AS pct_kept
FROM row_counts;


-- name: before_after
WITH before AS (
    SELECT
        SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END) AS price,
        SUM(CASE WHEN item IS NULL THEN 1 ELSE 0 END) AS item,
        SUM(CASE WHEN quantity IS NULL THEN 1 ELSE 0 END) AS quantity,
        SUM(CASE WHEN order_total IS NULL THEN 1 ELSE 0 END) AS order_total,
        SUM(CASE WHEN payment_method IS NULL THEN 1 ELSE 0 END) AS payment_method,
        SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END) AS order_date
    FROM typed_sales
),

after AS (
    SELECT
        SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END) AS price,
        SUM(CASE WHEN item IS NULL THEN 1 ELSE 0 END) AS item,
        SUM(CASE WHEN quantity IS NULL THEN 1 ELSE 0 END) AS quantity,
        SUM(CASE WHEN order_total IS NULL THEN 1 ELSE 0 END) AS order_total,
        SUM(CASE WHEN payment_method IS NULL THEN 1 ELSE 0 END) AS payment_method,
        SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END) AS order_date
    FROM filled_sales
)

SELECT
    b.column_name,
    b.missing AS missing_before,
    a.missing AS missing_after

FROM (
    UNPIVOT before
    ON COLUMNS(*)
    INTO NAME column_name VALUE missing
) b

JOIN (
    UNPIVOT after
    ON COLUMNS(*)
    INTO NAME column_name VALUE missing
) a

USING (column_name)
ORDER BY missing_before DESC;


-- name: revenue_by_item
SELECT
    item,
    SUM(quantity) AS units_sold,
    ROUND(SUM(order_total), 0) AS revenue
FROM clean_sales
GROUP BY item
ORDER BY revenue DESC;


-- name: clean_rows
SELECT *
FROM clean_sales
ORDER BY order_date, order_id;

