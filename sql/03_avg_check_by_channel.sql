CREATE OR REPLACE VIEW v_channel_avg_check AS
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
)

select
	u.channel,
	count(distinct c.order_id) as count_orders, coalesce(sum(revenue), 0) as total_revenue, 
	round(sum(revenue) / nullif(count(distinct c.order_id), 0), 2) as avg_check
from
	users as u
left join clean_orders as c 
on
	u.user_id = c.user_id
group by
	1
order by
	3 desc