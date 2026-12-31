CREATE OR REPLACE VIEW mart_ltv AS
-- Находим реально оплаченные заказы без дублей, отмен и возвратов
WITH clean_orders AS (
    SELECT order_id, user_id, order_date, revenue
    FROM (
        SELECT 
            order_id, user_id, order_date, revenue, status,
            ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_date) AS rn
        FROM orders
    ) t
    WHERE rn = 1 AND status = 'completed' AND revenue > 0
),

-- Находим, сколько денег принёс каждый платящий пользователь за 3 и 6 месяцев
user_ltv AS (
    -- Считаем выручку каждого платящего клиента за 90 и 180 дней с первого визита
    SELECT 
        u.channel,
        u.user_id,
        SUM(CASE WHEN o.order_date <= u.first_visit_date + INTERVAL '90 days' THEN o.revenue ELSE 0 END) AS rev_3m,
        SUM(CASE WHEN o.order_date <= u.first_visit_date + INTERVAL '180 days' THEN o.revenue ELSE 0 END) AS rev_6m
    FROM users u
    JOIN clean_orders o ON u.user_id = o.user_id
    WHERE u.first_visit_date <= '2025-06-30' 
    GROUP BY u.channel, u.user_id
)

-- Находим среднюю ценность клиента по каналам и считаем, насколько она выросла с 3-го по 6-й месяц
SELECT 
    channel,
    COUNT(user_id) AS paying_users_h1,
    ROUND(AVG(rev_3m), 2) AS ltv_3m,
    ROUND(AVG(rev_6m), 2) AS ltv_6m,
    ROUND((AVG(rev_6m) - AVG(rev_3m)) / NULLIF(AVG(rev_3m), 0) * 100, 1) AS growth_3m_to_6m_pct
FROM user_ltv
GROUP BY channel
ORDER BY ltv_6m DESC;