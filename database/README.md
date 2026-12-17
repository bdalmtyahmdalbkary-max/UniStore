# `database/` – schema and reference data

This folder is the **database-level** view of UniStore. It complements
`backend/database/` (which is executable Laravel code) with artefacts you can read,
diff and import directly into MySQL.

| File | Purpose |
|------|---------|
| `migrations/` | Laravel migration files (copy of `backend/database/migrations/`) |
| `seeders/` | Laravel seeders with the university catalogue (copy of `backend/database/seeders/`) |
| `schema.sql` | MySQL DDL for every table, generated from the migration state |
| `seed.sql` | `INSERT` statements for the 6 categories and 10 products |
| `README.md` | This document |

> The **source of truth** is always `backend/database/migrations/*.php`. The `.sql`
> files are generated outputs — regenerate them after changing a migration instead of
> editing them by hand.

## Tables

| Table | Key columns | Constraints |
|-------|-------------|-------------|
| `users` | `id`, `name`, `email`, `password`, `student_id`, `university`, `locale` | `email` unique |
| `categories` | `id`, `slug`, `name`, `name_ar`, `icon`, `color`, `sort_order`, `is_active` | `slug` unique |
| `products` | `id`, `category_id`, `slug`, `name`, `name_ar`, `price`, `old_price`, `currency`, `image_path`, `stock`, `rating`, `is_featured`, `is_active` | `slug` unique; FK `category_id` → `categories.id` `ON DELETE CASCADE` |
| `favorites` | `id`, `user_id`, `product_id` | `unique(user_id, product_id)`; both FKs `CASCADE` |
| `cart_items` | `id`, `user_id`, `product_id`, `quantity` (`smallint unsigned`, default 1) | `unique(user_id, product_id)`; both FKs `CASCADE` |
| `password_reset_codes` | `id`, `user_id`, `email`, `code_hash` (sha256), `attempts`, `expires_at`, `consumed_at`, `reset_token_hash`, `reset_token_expires_at`, `reset_completed_at` | FK `user_id` → `users.id` `CASCADE`; index on `email` |
| `personal_access_tokens` | Sanctum bearer tokens | polymorphic `tokenable` |
| `sessions`, `password_reset_tokens`, `migrations` | framework tables | – |

All tables are `InnoDB` with `utf8mb4` / `utf8mb4_unicode_ci`, which is required for the
Arabic product and category names.

### Relationship summary

```
users 1 ──< favorites >── 1 products >── 1 categories
users 1 ──< cart_items >── 1 products
users 1 ──< password_reset_codes
users 1 ──< personal_access_tokens
```

## Option A – let Laravel build it (recommended)

```bash
cd backend
php artisan migrate:fresh --seed
```

This runs the 6 migrations and seeds 6 categories, 10 products and 9 demo users.

## Option B – import the SQL files

```bash
mysql -u root -p -e "CREATE DATABASE unistore CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -u root -p unistore < database/schema.sql
mysql -u root -p unistore < database/seed.sql
```

`schema.sql` disables `FOREIGN_KEY_CHECKS` while it creates the tables, so the order of
`CREATE TABLE` statements does not matter; it re-enables them at the end.

## Regenerating the exports

```bash
cd backend && php artisan migrate:fresh --seed
mysqldump -u root --no-data --skip-comments --skip-add-drop-table unistore  > ../database/schema.sql
mysqldump -u root --no-create-info --complete-insert --skip-triggers \
          unistore categories products                                    > ../database/seed.sql
```

## Seeded campus catalogue

| Category | Products |
|----------|----------|
| Stationery | Spiral Notebook Set (3 pcs), Premium Pen Set (5 pcs) |
| Electronics | Graphing Calculator CX, USB Flash Drive 64GB, Wireless Study Headphones, LED Study Desk Lamp |
| Bags & Backpacks | Campus Backpack 25L |
| University Apparel | University Hoodie |
| Engineering Tools | Geometry Set Pro |
| Lab Supplies | Lab Safety Goggles |

Demo account created by `UserSeeder`: `student@unistore.app` / `Password123`.
