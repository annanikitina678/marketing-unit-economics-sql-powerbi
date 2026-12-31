CREATE OR REPLACE VIEW mart_unit_economics AS
WITH clean_orders AS (
    -- 1. Убираем дубликаты, отмены/возвраты и отрицательные суммы
    SELECT 
        order_id,
        user_id,
        order_date,
        revenue
    FROM (
        SELECT 
            order_id,
            user_id,
            order_date,
            revenue,
            status,
            ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_date) AS rn
        FROM orders
    ) t
    WHERE rn = 1
      AND status = 'completed'
      AND revenue > 0
),
channel_costs AS (
    -- 2. Считаем общие расходы на маркетинг по каждому каналу
    SELECT 
        channel,
        SUM(spend) AS total_spend
    FROM marketing_costs
    GROUP BY channel
),
channel_sales AS (
    -- 3. Считаем пользователей, покупателей и выручку по каналам
    SELECT 
        u.channel,
        COUNT(DISTINCT u.user_id) AS total_users,
        COUNT(DISTINCT o.user_id) AS paying_users,
        COALESCE(SUM(o.revenue), 0) AS total_revenue
    FROM users u
    LEFT JOIN clean_orders o ON u.user_id = o.user_id
    GROUP BY u.channel
)
-- 4. Собираем итоговую таблицу и считаем CAC, LTV и ROAS
SELECT 
    s.channel,
    s.total_users,
    s.paying_users,
    ROUND(COALESCE(c.total_spend, 0), 2) AS total_spend,
    ROUND(s.total_revenue, 2) AS total_revenue,
    ROUND(COALESCE(c.total_spend, 0) / NULLIF(s.paying_users, 0), 2) AS cac,
    ROUND(s.total_revenue / NULLIF(s.paying_users, 0), 2) AS ltv,
    ROUND(s.total_revenue / NULLIF(c.total_spend, 0), 2) AS roas
FROM channel_sales s
left JOIN channel_costs c ON s.channel = c.channel
ORDER BY total_revenue DESC;

