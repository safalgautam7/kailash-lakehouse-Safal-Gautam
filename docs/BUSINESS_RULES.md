# Business rules

What the data means at Kailash Mart. The silver and gold SQL and the assistant's system prompt must both follow this file, so a word means the same thing in a table and in a chat answer.

**Status: agreed by me on 31 Dec 2026.** Kailash Mart is fictional, so there is no shop to ask and we define the rules ourselves. Rule 2 is checked again if we get real data. If we don't, it stays. Each rule is based on retail practice, an official source or our own data, and the "Why" section says which.

## The rules

| # | Topic | Rule | In the tables | What the assistant says |
|---|---|---|---|---|
| 1 | Revenue | Net sales: `SUM(net_amount)`, after discounts, for valid lines only | `fact_sales.net_amount` | "Revenue" always means this |
| 2 | Negative quantity | Not a sale, and not treated as a return, because nothing links it to an earlier sale | Reject in silver: `negative_quantity` | Returns are not recorded, so it cannot report them |
| 3 | Repeated line | The same `(order_id, line_no)` with the same values is one sale stored twice | Keep one in silver, count the rest as removed duplicates | Nothing. It never sees them |
| 4 | Future date | An order dated after the load time is an error. We do not guess the real date | Reject in silver: `future_date`. The watermark ignores it | Nothing. It never sees them |
| 5 | Unknown product, or no customer | The sale is real, so it counts. Only the description is missing | Keep it, with key `-1` | Shows it as "Unknown" and does not hide it |
| 6 | Weekend | Saturday and Sunday | `dim_date.is_weekend` | Compares the average per day, and names the two days |
| 7 | Public holiday | Not loaded yet. Later: a day the Nepal Gazette lists as a holiday for the whole country | `dim_date.is_public_holiday` stays empty (`NULL`), never `false` | Says it has no holiday data yet |
| 8 | Comparing periods | Calendar months. If a month is not finished, compare the same number of days. For one day or week, compare with 364 days earlier | Nothing extra. `dim_date` is our only calendar table | Names both periods |

City names are only tidied (spaces and capitals). That is cleaning, not a business rule.

## Why

Counts are from 30 and 31 Dec 2026. They are evidence only. Never put them in code.

**1. Revenue.** The brief fixes the formula. It matches the usual meaning of net sales: gross sales minus discounts, returns and allowances ([Shopify](https://www.shopify.com/blog/net-sales)). We have no returns or allowances to subtract.

**2. Negative quantity.** Many tills do record a return as a negative line. They also look up the original receipt and ask for a reason ([Microsoft Dynamics 365](https://learn.microsoft.com/en-us/dynamics365/commerce/pos-returns)). Our source has neither, and the 200 lines do not behave like returns:

- Of the 116 with a known customer, only 6 (5.2%) had bought that product before. For normal lines it is 5.4% (sample of 5,000). Returns should be far higher.
- 43 have a positive discount, so the formula gives back more than the item cost. Example: -1 x 140.00 - 7.00 = -147.00.
- Their sizes and share of discounts match normal sales.

They look like normal sales with the wrong sign, but we cannot prove it, so we do not flip the sign. Rejecting them raises revenue by Rs 138,918.25 compared with the raw source total. Reconciliation must show this amount.

If real data arrives, run the same check again. If most of these customers had bought the product before, or the lines point to an earlier receipt, they are returns and this rule must change. Bronze keeps every row, so nothing is lost by rejecting them now.

**3. Repeated line.** All 1,200 repeats match in every column. If a repeat ever has different values, stop and look. This rule does not cover it.

**4. Future date.** A sale cannot happen after it is loaded. The 5 orders look exactly 40 years late, but correcting them would be a guess. They hold 22 lines worth Rs 8,267.25.

**5. Unknown.** Kimball's advice is to avoid empty keys in a fact table and point to a default "unknown" row instead ([Kimball Group](http://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/fact-table-null)). The brief asks for the same.

**6. Weekend.** Our shops are busy on both days: about 850 orders on an average Saturday or Sunday, against about 680 on other days. This is true both before and after April 2026, when the government [added Sunday](https://kathmandupost.com/national/2026/04/05/government-announces-two-day-weekend-amid-fuel-crisis) to the weekend for offices and schools. So one rule fits all our dates.

**7. Public holiday.** No question in the brief needs it, so the dates come later. Until then the column is empty, because `false` would say that Dashain was not a holiday. When we fill it, the source is the Home Ministry's yearly notice in the Nepal Gazette, for [2082](https://www.moha.gov.np/page/government-and-public-holidays-in-2082) and [2083](https://www.moha.gov.np/page/government-and-public-holidays-in-2083). Our orders fall in both years.

- Count sections 2.1 (festivals) and 6.1 (national days), which cover the whole country.
- Leave out holidays for one community, women staff, schools, or the Kathmandu Valley only. We also have shops in Pokhara.
- Fagu Purnima (Holi) has two dates. Use the hill district date, because all our cities are in hill districts.
- The notice gives no date for the two Eids. One-off holidays, such as an election, are not in it either. Each needs its own source, or stays out.
- The 2083 notice ends on 13 Apr 2027. After that we do not know the holidays, so `dim_date` should not go further until the next notice is added.
- No day in our data has zero orders, so the shops stay open on holidays. The flag means an official holiday, not that the shop was closed.

**8. Comparing periods.** The brief asks about "last month" and "the same month last year", which are calendar months. 364 days is exactly 52 weeks, so the weekdays match. We do not keep an ISO week table: weeks do not fit into months, and the ISO year can differ from the normal year. An extra weekend day changes a month by less than 1%. Festivals that move, such as Dashain, matter more, and only holiday dates can explain those.

## Changing a rule

Agree it first, add it to `docs/DECISIONS.md`, then change this file, the SQL and the system prompt together.
