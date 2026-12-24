# CDEBite Unified Data Platform
CDEBite Unified Data Platform

An end-to-end data platform for CDEBite, an on-demand food delivery company in Portugal (Lisbon, Porto, Braga, Coimbra). It ingests data from three disconnected systems, lands it untouched in a cloud data lake, loads it into a warehouse, and models it with dbt so finance, operations and marketing can trust the numbers.

Built as the capstone project for the Core Data Engineers Bootcamp.

## 1. Background and problem

CDEBite's data lives in three places that evolved independently:

| System | What it holds |
|---|---|
| Supabase PostgreSQL | Transactions: users, restaurants, couriers, orders, order items, payments |
| AWS S3 (Parquet) | High-frequency app events and courier GPS pings |
| Google Sheets (4 trackers) | Courier shifts and bonuses, promo campaigns, restaurant commission contracts, support refunds |

This caused four blind spots for leadership:

1. **Unclear order profitability.** Commission rates, discounts, payment retries and refunds sit in different systems.
2. **Unexplained delivery delays.** No one can tell whether the cause is restaurant prep, courier transit or peak hours.
3. **Unverified marketing performance.** It is unknown which promo codes drive repeat orders.
4. **Data reliability.** Duplicates, inconsistent formats and late data cause reporting disagreements.

This project unifies the three sources into one tested, documented warehouse that answers those questions.

---

## 2. Architecture
<img width="782" height="486" alt="cdebite-architectural desgin" src="https://github.com/user-attachments/assets/0f5c1dbc-d8a8-449a-8e7f-42df2e7a6096" />

