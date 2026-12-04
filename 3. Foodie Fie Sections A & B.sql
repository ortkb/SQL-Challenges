select * from subscriptions;
select * from plans;

select 
    *
from
    subscriptions  
left join 
    plans
on
    subscriptions.plan_id = plans.plan_id;
-- Most customers start on a week-long trial before taking on a basic or pro subscription. 


-- Section B: 

-- How many customers has foodie-fi ever had?
select 
    count(distinct customer_id)
from
    subscriptions;

-- What is the monthly distribution of trial plan start_date values for our dataset - use the start of the month as the group by value

select  
    monthname(start_date) as month
    ,month(start_date) as monthnum
    ,count(*) as trials_count
from
    subscriptions  
left join 
    plans
on
    subscriptions.plan_id = plans.plan_id
where
    plans.plan_id = 0 
group by 
    month, monthnum
order by 
    monthnum
;

-- What plan start_date values occur after the year 2020 for our dataset? Show the breakdown by count of events for each plan_name

select 
    plan_name
    ,count(*) as plan_count
from
    subscriptions  
left join 
    plans
on
    subscriptions.plan_id = plans.plan_id
where 
    start_date >= '2020-01-01'
group by 
    plan_name
;
-- What is the customer count and percentage of customers who have churned rounded to 1 decimal place?

select 
    plan_name
    ,count(*) as churn_count
    ,round(count(distinct customer_id) / 
        (
        select 
            count(distinct customer_id)
        from
            subscriptions
        ), 1) as churn_percent
from
    subscriptions  
left join 
    plans
on
    subscriptions.plan_id = plans.plan_id
where 
    plan_name = 'churn'
group by 
    plan_name
;

-- How many customers have churned straight after their initial free trial - what percentage is this rounded to the nearest whole number?

with current_previous_plan as (
    select
        customer_id
        ,plan_name
        ,lag(plan_name) over (partition by customer_id order by start_date asc) as previous_plan_name
        --,count(customer_id) as customer_count
    from
        subscriptions  
    left join 
        plans
    on
        subscriptions.plan_id = plans.plan_id
)

select 
    count(customer_id) as customers_who_churn_after_trial
    ,(
        select
            count(distinct customer_id)
        from 
            subscriptions
    ) as total_customers
    , round((customers_who_churn_after_trial/total_customers)*100) as immediate_churn_percent
from
    current_previous_plan
where plan_name = 'churn' and previous_plan_name = 'trial'
;

-- What is the number and percentage of customer plans after their initial free trial?

with current_previous_plan as (
    select
        customer_id
        ,plan_name
        ,lag(plan_name) over (partition by customer_id order by start_date asc) as previous_plan_name
        --,count(customer_id) as customer_count
    from
        subscriptions  
    left join 
        plans
    on
        subscriptions.plan_id = plans.plan_id
)

select
    plan_name
    ,count(distinct customer_id) as count
    ,count / (
        select
            count(distinct customer_id)
        from 
            subscriptions
    ) as percent
from
    current_previous_plan
where 
    previous_plan_name = 'trial'
group by plan_name;

-- What is the customer count and percentage breakdown of all 5 plan_name values at 2020-12-31?

with data_at_2020_12_31 as (
    select
        *
    from
        subscriptions  
    where   
        start_date <= '2020-12-31'::date
)
,full_list as (
    select
        customer_id
        ,plan_name
        ,start_date
    from
        data_at_2020_12_31  
    left join 
        plans
    on
        data_at_2020_12_31.plan_id = plans.plan_id
)
,max_date as (
    select
        customer_id
        ,max(start_date) as start_date
    from 
        data_at_2020_12_31
    group by customer_id
)

select
    count(mxd.customer_id) as count
    ,count / (
        select
            count(distinct customer_id)
        from 
            max_date
    ) as percent
    
from 
    max_date mxd
join 
    full_list
on
    mxd.customer_id = full_list.customer_id
    and mxd.start_date = full_list.start_date
group by plan_name
;

-- How many customers have upgraded to an annual plan in 2020?

select
    count(distinct customer_id) as count
from
    subscriptions  
left join 
    plans
on
    subscriptions.plan_id = plans.plan_id
where 
    plan_name = 'pro annual' 
    and year(start_date) = 2020
;


-- How many days on average does it take for a customer to an annual plan from the day they join Foodie-Fi?

with annual_plan_date as(
select
    customer_id
    ,start_date as annual_plan_date
from
    subscriptions  
left join 
    plans
on
    subscriptions.plan_id = plans.plan_id
where 
    plan_name = 'pro annual' 
)

,initial_start_date as (
    select
        customer_id
        ,min(start_date) as initial_start_date
    from
        subscriptions  
    left join 
        plans
    on
        subscriptions.plan_id = plans.plan_id
    group by customer_id
)

select 
    avg(
        datediff('days' ,initial_start_date, annual_plan_date) 
    ) as avg_days_before_annual_plan
from 
    annual_plan_date apd
inner join
    initial_start_date isd
on 
    apd.customer_id = isd.customer_id
;

-- Can you further breakdown this average value into 30 day periods (i.e. 0-30 days, 31-60 days etc)

with annual_plan_date as(
select
    customer_id
    ,start_date as annual_plan_date
from
    subscriptions  
left join 
    plans
on
    subscriptions.plan_id = plans.plan_id
where 
    plan_name = 'pro annual' 
)

,initial_start_date as (
    select
        customer_id
        ,min(start_date) as initial_start_date
    from
        subscriptions  
    left join 
        plans
    on
        subscriptions.plan_id = plans.plan_id
    group by customer_id
)
,datediffs as (
select 
    datediff('days' ,initial_start_date, annual_plan_date) as difference
from 
    annual_plan_date apd
inner join
    initial_start_date isd
on 
    apd.customer_id = isd.customer_id
)

select 
    avg(
        IFF(
            difference >= 0 
            and difference <= 30
            ,difference
            ,null
        ) 
    ) as "0_to_30_days"
    ,avg(
        IFF(
            difference > 31 
            and difference <= 60
            ,difference
            ,null
        ) 
    ) as "31_to_60_days"
    ,avg(
        IFF(
            difference > 61 
            and difference <= 90
            ,difference
            ,null
        ) 
    ) as "61_to_90_days"
    ,avg(
        IFF(
            difference > 91 
            and difference <= 120
            ,difference
            ,null
        ) 
    ) as "91_to_120_days"
    ,avg(
        IFF(
            difference > 121
            and difference <= 150
            ,difference
            ,null
        ) 
    ) as "121_to_150_days"
from 
    datediffs
;

-- How many customers downgraded from a pro monthly to a basic monthly plan in 2020?

with current_previous_plan as (
    select
        customer_id
        ,plan_name
        ,lag(plan_name) over (partition by customer_id order by start_date asc) as previous_plan_name
        ,start_date
        --,count(customer_id) as customer_count
    from
        subscriptions  
    left join 
        plans
    on
        subscriptions.plan_id = plans.plan_id
)

select 
    count(distinct customer_id)
from
    current_previous_plan
where 
    year(start_date) = 2020
    and plan_name = 'basic monthly' 
    and previous_plan_name = 'pro monthly' -- There are no records that downgraded from pro monthly to basic monthly. 
;
