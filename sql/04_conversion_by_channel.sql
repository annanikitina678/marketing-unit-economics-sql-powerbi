CREATE OR REPLACE VIEW v_channel_conversion AS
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
	count(distinct u.user_id) as count_users,
	count(distinct c.user_id) as count_buyers,
	round(count(distinct c.user_id) * 1.0 / nullif(count(distinct u.user_id), 0), 4) as cr_rate
from
	users u
left join clean_orders c on
	u.user_id = c.user_id
group by
	1
order by
	4 desc