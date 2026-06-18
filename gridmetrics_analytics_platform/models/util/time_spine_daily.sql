{{
    config(
        materialized='view',
    )
}}

with days as (

    {{
        dbt.date_spine(
            'day',
            "cast('2000-01-01' as date)",
            "cast('2030-01-01' as date)",
        )
    }}

),

final as (
    select cast(date_day as date) as date_day
    from days
)

select *
from final
where date_day > add_months(current_date(), -48)
  and date_day < date_add(current_date(), 30)
