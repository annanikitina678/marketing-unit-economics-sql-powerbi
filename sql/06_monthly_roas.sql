CREATE OR REPLACE VIEW v_monthly_roas as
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

a5 as (select date_trunc('month', date):: DATE as month, sum(spend) as sum_spending 
  from marketing_costs 
  group by 1 
  order by 1), 

  a6 as (select date_trunc('month',order_date)::DATE as month, sum(revenue) as revenue
  from clean_orders
  group by 1)
  
  select a5.month, sum_spending, a6.revenue, round( a6.revenue * 1.0 / sum_spending, 2) as ROAS
  from a5 full join a6 on a5.month = a6.month 
  order by 1