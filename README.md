# LibraNet — Library Catalogue, Lending, Reservation & Acquisition Management System

Pure MySQL 8.0 database implementation of **LibraNet** (BCNF-normalized 18-table relational schema, views, stored functions, triggers, transactions, and cursor-based stored procedures).

## Project Structure

- `01_schema_tables.sql` — `libranet` database and all 18 normalized tables with constraints
- `02_seed_dummy_data.sql` — Sample dataset across all 18 tables
- `03_views.sql` — Reporting views (`vw_active_loans`, `vw_book_availability`)
- `04_functions_and_triggers.sql` — Stored functions (UC1) and triggers (UC3, UC4, UC6)
- `05_stored_procedures_and_uc.sql` — Stored procedures (UC2, UC5, UC6) and interactive CLI `menu()` / `run(opt)`
- `06_demo_queries.sql` — Verification queries and `CALL run(1);`–`CALL run(9);`
- `run_all.sql` — Master MySQL CLI loader (`SOURCE run_all.sql;`)

## How to Run (MySQL 8.0 CLI)

```bash
cd LibraNet_SQL_Project
mysql -u root -p
```

```sql
SOURCE run_all.sql;
CALL menu();
CALL run(1);
```

## How to Run (MySQL Workbench)

Open and execute `01_schema_tables.sql` through `05_stored_procedures_and_uc.sql` sequentially using **File → Open SQL Script...** (`Ctrl + Shift + Enter`), then run queries from `06_demo_queries.sql`.
