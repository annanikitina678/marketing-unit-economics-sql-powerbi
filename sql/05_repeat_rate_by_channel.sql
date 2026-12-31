
CREATE OR REPLACE VIEW v_channel_repeat_rate AS
with clean_orders as (
select
	order_id,
	user_id,
	order_date,
	revenue,
	status
from
	(
	select
		order_id,
		user_id,
		order_date,
		revenue,
		status,
		row_number() over(partition by order_id order by order_date) as c_o
	from
		orders
	where
		status = 'completed'
		and revenue > 0) as t
where
	c_o = 1
),

a3 as( select
        u.channel,
        u.user_id,
        COUNT(distinct c.order_id) as orders_cnt
    from users as u
    inner join clean_orders as c
        on u.user_id = c.user_id
    group by u.channel, u.user_id)
    
  select
	channel,
	count(user_id) as count_buyers,
	count(user_id) filter (
	where orders_cnt > 1) as repeat_customers_cnt,
	round(count(user_id) filter (where orders_cnt > 1) * 100.0 / count(user_id), 2) as repeat_rate_pct
from
	a3
group by
	1