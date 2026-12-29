use Flipkart_sales;
select * from dbo.salesdata ;

--Data Cleaning
--Remove Duplicates
with duplicates as (
     select *, ROW_NUMBER()over(PARTITION by 
     [OrderDate], [OrderID],[Delivery Date], [CustomerID],
     [Customer Age],[Customer Gender], [Location],[Zone], [Delivery Type],[Product Category],
     [SubCategory],[Product],[Unit Price], [Shipping Fee],[Order Quantity],[Sale Price], 
     [Status], [Reason],[Rating]
     order by [OrderID]) as Row_num 
     from dbo.salesdata)
select * from duplicates where Row_num>1;


BEGIN TRANSACTION;

WITH DuplicateCTE AS (
    SELECT ROW_NUMBER() OVER (PARTITION BY [OrderDate], [OrderID],[Delivery Date], [CustomerID],
    [Customer Age],[Customer Gender], [Location],[Zone], [Delivery Type],[Product Category],
    [SubCategory],[Product], [Unit Price], [Shipping Fee], [Order Quantity], [Sale Price], 
    [Status], [Reason], [Rating] 
    ORDER BY (Select Null)) AS RowNum FROM dbo.salesdata)
DELETE FROM DuplicateCTE
WHERE RowNum > 1;

select * from dbo.salesdata;

select * from dbo.salesdata where [OrderID]=5116087;

BEGIN TRANSACTION;

DELETE TOP (1)
    FROM dbo.salesdata
    WHERE [OrderID] = 5116087

-- Check that only 1 row was deleted
SELECT @@ROWCOUNT AS RowsDeleted;

select * from dbo.salesdata;
 
--add Total sales Price per product
alter table dbo.salesdata add[Total sale Price] decimal(18,2);
update dbo.salesdata set [Total sale Price] =[Sale Price]*[Order Quantity];

--Sales performance analysis

--Total Revenue Amount vs Total Purchase Amount
select sum([Total sale Price]) as Total_Revenue
from dbo.salesdata;

--total number of orders
select count(distinct OrderID) as Total_order from dbo.salesdata;

select count([OrderID]) from dbo.salesdata;

--Total Quantity of Producyt sold
select [Product Category],sum([Order Quantity]) as Total_quantity_sold 
    from dbo.salesdata 
    group by [Product Category] 
    order by 2 desc;

--Average order value
SELECT sum([Total sale Price]) / nullif(Cast(count(distinct OrderID)as decimal(10,2)),0) 
    as Average_order_value 
    from dbo.salesdata;

--Average Selling Price
SELECT sum([Total sale Price]) / sum([Order Quantity]) as Average_selling_value 
    from dbo.salesdata;

--Highest Monthly Revenue
select  Datename(Month,[OrderDate]) as Month, 
        Sum([Total sale Price]) as Total_Monthly_Revenue 
        from dbo.salesdata 
        group by Datename(Month,[OrderDate]) 
        order by 2 desc; 

--Highest Yealy Revenue
select YEAR([OrderDate]) as Year, 
        Sum([Total sale Price]) as Total_yearly_Revenue 
        from dbo.salesdata 
        group by YEAR([OrderDate]) 
        order by 2 desc; 

--Average Shipping Fees
select round(avg([Shipping Fee]),4) AS Average_shipping_fee 
       from dbo.salesdata;

select [Zone],  Round(AVG([Shipping Fee]),2)AS Average_shipping_fee 
       from dbo.salesdata 
       group by Zone 
       order by 2 asc;

select [Location],  Round(AVG([Shipping Fee]),2)AS Average_shipping_fee 
        from dbo.salesdata 
        group by Location 
        order by 2 asc;


--Most Selling Days 
select DATENAME(WEEKDAY,([OrderDate])) as Day_Name, 
       Count(distinct([OrderID])) as Total_order,
       Sum([Total sale Price]) as Total_revenue,
       Sum([Order Quantity]) as Total_quantity  
       from dbo.salesdata
       group by DATENAME(WEEKDAY,([OrderDate])), 
       datepart(WEEKDAY,([OrderDate])) 
       order by 3 desc;


--Monthly revenue growth
with 
    salesmonth as (select  Datename(month,[OrderDate]) as Sales_Month,
    sum([Total sale Price]) as Revenue from dbo.salesdata 
    group by Datename(month,[OrderDate])), 

    previoussales as (select Sales_Month, Revenue, ISNULL(lag(Revenue) 
    over(Order by Sales_Month),0) as Previous_revenue from salesmonth),

    percentagegrowth as(select Sales_Month, Revenue,Previous_revenue, 
    Revenue-Previous_revenue as Difference_, cast((Revenue-Previous_revenue)*100.0/
    nullif(Previous_revenue,0) as decimal(10,2)) as percentage_ from previoussales )

select Sales_Month, Revenue, Previous_revenue,ISNULL(Difference_,0)AS Difference_,
ISNULL(percentage_,0) AS percentage_
from percentagegrowth order by 1;


--Yearly Revenue Growth
with 
    salesyear as (select year([OrderDate]) as Sales_Year,
    sum([Total sale Price]) as Revenue from dbo.salesdata group by year([OrderDate])), 

    previoussales as (select Sales_Year, Revenue, ISNULL(lag(Revenue) 
    over(Order by Sales_Year),0) as Previous_revenue from salesyear ),

    percentagegrowth as(select Sales_Year,Revenue,Previous_revenue, 
    Revenue-Previous_revenue as Difference_, cast((Revenue-Previous_revenue)*100.0/
    nullif(Previous_revenue,0) as decimal(10,2)) as percentage_ from previoussales )

select Sales_Year,Revenue,
Previous_revenue,
isnull(Difference_,0) as Difference_, 
isnull(percentage_,0) as Percentage_ 
from percentagegrowth order by 1;




--Product analysis

-- Highest revenue generate product
--Product Category 
select [Product Category],sum([Total sale Price]) as Product_Category_Total_revenue, 
       Round(AVG([Total sale Price]),2) as Average_Revenue 
    from dbo.salesdata 
    group by [Product Category] 
    order by 2 desc;

--Product Sub Category 
select top 10 [SubCategory],sum([Total sale Price]) as Sub_Product_Total_revenue, 
              Round(AVG([Total sale Price]),2) as Average_Revenue 
            from dbo.salesdata 
        group by [SubCategory] 
      order by 2 desc;

--Product by Revenue 
select [Product],sum([Total sale Price]) as Product_Total_revenue, 
        Round(AVG([Total sale Price]),2) as Average_Revenue 
       from dbo.salesdata 
    group by [Product] 
   order by 2 desc;

--Lowest Selling Products
select [Product],sum([Total sale Price]) as Product_Total_revenue, 
        Round(AVG([Total sale Price]),2) as Average_Revenue 
       from dbo.salesdata 
      group by [Product] 
     order by 2 asc;

--Highest Quantity Sold Product
select top 1 [Product],sum([Order Quantity]) as Highest_selling_product 
    from dbo.salesdata 
   group by Product 
  order by 2 desc;

--Highest Rating Product
select  top 20 [Product], COUNT([Rating]) AS Total_Ratings 
               from dbo.salesdata 
              where [Rating] is not null 
            group by [Product] 
          order by 2 desc;


--Age group wise revenue
with sales_age as (
     select case 
                when [Customer Age] is null then 'Missing Value'
                when [Customer Age]<20 then 'Under 20'
                when [Customer Age] between 20 and 29 then '20 to 29'
                when [Customer Age] between 30 and 39 then '30 to 39'
                when [Customer Age] between 40 and 49 then '40 to 49'
                when [Customer Age] between 50 and 59 then '50 to 59'
                when [Customer Age] >=60 then 'Above 60'
            End as Age_group ,
       [Total sale Price] , [OrderID] from dbo.salesdata)

select Age_group , Sum([Total sale Price]) as Total_revenue,Count([OrderID]) as Total_order
from sales_age 
group by Age_group 
order by 2 desc;


--update data M to Male and F to Female
UPDATE dbo.salesdata
    SET [Customer Gender] = CASE [Customer Gender]
        WHEN 'F' THEN 'Female'
        WHEN 'M' THEN 'Male'
        ELSE [Customer Gender]
    END
WHERE [Customer Gender] IN ('F', 'M');

--Most gender Order product 
select [Customer Gender], count(Distinct[OrderID]) as Total_order from dbo.salesdata 
    group by [Customer Gender] order by 2 desc;



--Top 10 Location and Zone of Most Customer
select top 10 [Location] , [Zone], count(Distinct(CustomerID)) as Unique_Customer 
            from dbo.salesdata 
        group by [Location], [Zone] 
      order by 3 desc;

--top Customer palced Most order
select top 10 [CustomerID], Count(distinct[OrderID])as Total_order, 
              sum([Total sale Price]) as Total_Revenue 
            from dbo.salesdata 
          group by [CustomerID]
        order by 2 desc;

--Age Group has the highest Average order value 
with Average_age_order as (
        select case 
                    when [Customer Age] is null then 'Missing Value'
                    when [Customer Age]<20 then 'Under 20'
                    when [Customer Age] between 20 and 29 then '20 to 29'
                    when [Customer Age] between 30 and 39 then '30 to 39'
                    when [Customer Age] between 40 and 49 then '40 to 49'
                    when [Customer Age] between 50 and 59 then '50 to 59'
                    when [Customer Age] >=60 then 'Above 60'
                End as Age_group ,
                [Total sale Price] , [OrderID] from dbo.salesdata)

select Age_group,
cast(Sum([Total sale Price])*1.0/nullif(Count(distinct[OrderID]),0) as decimal(10,2)) as Average_order_value
from Average_age_order 
group by Age_group 
order by 2 desc;

--Average Spending Per Customer
Select Count(Distinct[CustomerID]) as Total_customer, sum([Total sale Price]),
       Cast(sum([Total sale Price])*1.0/Nullif(Count(Distinct[CustomerID]),0)  
        as decimal(10,2)) as Average_Spending_per_customer
from dbo.salesdata

--location generates the highest revenue
select top 10 [Location], sum([Total sale Price]) as Total_revenue, 
              Count(Distinct([OrderID])) as Total_orders, Sum([Order Quantity]) as Total_Quantity
        from dbo.salesdata 
       group by Location 
     order by 2 desc;

--zone performs best
select [Zone], sum([Total sale Price]) as Total_revenue, Count(Distinct([OrderID])) as Total_orders, 
        Sum([Order Quantity]) as Total_Quantity, 
        Cast(AVG([Rating]) as decimal(10,2)) as Average_rating
      from dbo.salesdata 
     group by Zone 
   order by 2 desc;

--zone has the lowest sales
select top 1 [Zone], sum([Total sale Price]) as Total_revenue, 
            Count(Distinct([OrderID])) as Total_orders, 
            Sum([Order Quantity]) as Total_Quantity
        from dbo.salesdata 
      group by Zone 
    order by 2 asc;

--location has the highest number of orders
select [Location], Count(Distinct([OrderID])) as Total_orders
        from dbo.salesdata 
       group by Location 
      order by 2 desc OFFSET 1 ROW
FETCH NEXT 5 ROWS ONLY;

select top 1 [Location], 
            Count(Distinct([OrderID])) as Total_orders
        from dbo.salesdata 
       group by Location 
     order by 2 desc;

--zone has the highest average order value
select [Zone],Count(Distinct[OrderID]) as Total_orders,  sum([Total sale Price]) as Total_revenue, 
       Cast(sum([Total sale Price])*1.0/nullif(Count(Distinct[OrderID]),0) as decimal(10,2)) 
        as Average_order_value
      from dbo.salesdata 
     group by Zone 
    order by 3 desc;

--revenue vary across different locations
select top 10 [Location],[Zone], sum([Total sale Price]) as Total_revenue, 
            Count(Distinct([OrderID])) as Total_orders, 
            Sum([Order Quantity]) as Total_Quantity,
            Cast(sum([Total sale Price])*1.0/nullif(Count(Distinct[OrderID]),0) as decimal(10,2)) 
            as Average_order_value
        from dbo.salesdata 
       group by [Location],[Zone] 
      order by 3 desc;

select top 10 [Location],[Zone], sum([Total sale Price]) as Total_revenue 
          from dbo.salesdata 
         group by [Location],[Zone] 
        order by 3 desc;


--Delivery and order status analysis
--delivery type is most popular
select [Delivery Type], count(distinct([OrderID]))as Total_order 
    from dbo.salesdata 
   group by [Delivery Type] 
  order by 2 desc;

--delivery type generates the highest revenue
select [Delivery Type], Sum([Total sale Price]) as Total_revenue 
        from dbo.salesdata 
       group by [Delivery Type] 
      order by 2 desc;

--percentage of orders Staus
--Returned
select count(distinct[OrderID]) as Total_Order, 
       count(distinct case when [Status]='Returned' then [OrderID] end) as Returned_order,
       cast(count(distinct case when[Status]='Returned' then [OrderID] end)*100.0/
       nullif(count(distinct[OrderID]),0)as decimal(10,2)) as Percentage_of_Returened_order
    from dbo.salesdata

--Delivered
select count(distinct[OrderID]) as Total_Order, 
        count(distinct case when [Status]='Delivered' then [OrderID] end) as Returned_order,
        cast(count(distinct case when[Status]='Delivered' then [OrderID] end)*100.0/
        nullif(count(distinct[OrderID]),0)as decimal(10,2)) as Percentage_of_Delivered_order
      from dbo.salesdata

--Both
select [Status],count(distinct[OrderID]) as Total_Order, 
       cast(count(distinct[OrderID])*100.0/nullif((select count(distinct[OrderID]) 
       from dbo.salesdata),0) as decimal(10,2)) as Percentage_of_Order_Status 
     from dbo.salesdata 
    group by [Status] 
   order by 3 desc


--the most common reasons are for returned orders
--select [Status],[Reason] from dbo.salesdata where [Status]='Returned' group by[Status],[Reason];
select top 1 [Status],[Reason], count(distinct[OrderID]) as Count_of_Reason from dbo.salesdata
         Where [Status]='Returned'
       group by[Status], [Reason] 
     order by 3 desc;

--average delivery time
select [Delivery Type], AVG(DATEDIFF(DAY, [OrderDate],[Delivery Date])) 
       as Average_delivery_time_in_Days
      from dbo.salesdata 
     group by [Delivery Type] 
   order by 2 asc;


 
--delivery type has the fastest delivery time
select [Delivery Type], AVG(DATEDIFF(DAY, [OrderDate],[Delivery Date])) as Average_delivery_time_in_Days,
       min(DATEDIFF(DAY, [OrderDate],[Delivery Date])) as Minimum_delivery_time_in_Days,
       max(DATEDIFF(DAY, [OrderDate],[Delivery Date])) as Maximum_delivery_time_in_Days
    from dbo.salesdata 
   group by [Delivery Type] 
 order by 2 asc;

--Customer satisfaction analysis
--the average customer rating
select cast(avg([Rating])as decimal(10,2)) as Average_Rating from dbo.salesdata ;

--product category has the highest rating
select [Product Category], COUNT(Rating) AS Total_Ratings 
    from dbo.salesdata 
    where Rating is not null 
   group by [Product Category] 
  order by 2 desc;

--product has the lowest rating
select top 1 [Product], COUNT(Rating) AS Total_Ratings 
     from dbo.salesdata 
     where Rating is not null 
   group by [Product] 
 order by 2 asc;

--location has the highest customer satisfaction
select top 10 [Location],cast(avg([Rating]) as decimal(10,2)) as Average_Rating, count(*) as Total_order
from dbo.salesdata group by [Location] order by 2 desc;

--delivery type affect customer ratings
select [Delivery Type], cast(avg([Rating]) as decimal(10,2)) as Average_rating,
        count(*) as Total_Order, Max([Rating]) as Maximum_rating,min([Rating]) as Minimum_rating
       from dbo.salesdata 
      group by [Delivery Type] 
     order by 2 desc;

--location has the highest customer satisfaction
with locationsales as 
     (select [Location], sum([Total sale Price]) as Total_revenue from dbo.salesdata 
      group by Location), 

     locationrank as(select [Location],Total_revenue, DENSE_RANK()over(order by Total_revenue desc) 
     as Sales_rank from locationsales )

select [Location], Total_revenue, Sales_rank  from locationrank 
where Sales_rank<=10  
order by 3 asc ;


--products have low ratings but high revenue
with productrevenue as
           (select [PRODUCT], sum([Total sale Price]) as Total_revunue, avg(cast([Rating]as decimal(10,2))) as Average_rating 
            from dbo.salesdata group by Product),
     overallaverage as (select AVG(Total_revunue) as Avg_Revenue,avg(Average_rating) 
     as Overall_rating from productrevenue)

select P.[PRODUCT],P.Total_revunue,P.Average_rating 
   from productrevenue P cross join overallaverage A
where P.Total_revunue>A.Avg_Revenue
and p.Average_rating <A.Overall_rating 
order by p.Total_revunue desc, p.Average_rating asc;



