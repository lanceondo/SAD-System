# SAD-System: Gym Membership System

A gym membership system built with PHP, PostgreSQL and Bootstrap, run with Docker.

**Features**

- Staff and admin login with separate access
- Add, edit and search members
- Record membership payments (cash or online) with a confirmation step
- Edit plan prices (admin)
- Check-in kiosk where members log in and out by name
- Dashboards, payment list, member check-in history and staff history

## What you need

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (installed and running)
- Git
- Optional: [pgAdmin](https://www.pgadmin.org/) to look at the database

You do **not** need to install PHP or PostgreSQL. Docker provides both.

## Setup

1. Get the code:

   ```
   git clone https://github.com/riveracharlie/SAD-gym.git
   cd SAD-gym
   ```

2. Open Docker Desktop and wait until it says the engine is running.

3. Start everything:

   ```
   docker compose up --build
   ```

   The first start creates the database and runs every file in the `database` folder in number order (01, 02, 03 ...). Leave this terminal open while you use the system.

4. Open the system in your browser:

   | Page | Address |
   |---|---|
   | Log in | http://localhost:8080/login.php |
   | Check-in kiosk | http://localhost:8080/kiosk.php |

## Default logins

| Role | Username | Password |
|---|---|---|
| Admin | `superadmin` | `admin123` |
| Staff | `staff1` | `staff123` |

**Change these before using the system for real.** They are written in `database/02_seed_basics.sql`, so anyone who has the code knows them. Passwords are stored scrambled in the database after the first login. To add more staff, log in as admin and open **Staffs**.

## Using the system

- **Admin:** dashboard, members (view and edit), activities, payments, staffs (add staff, reset passwords, login history) and plans (edit prices).
- **Staff:** dashboard (with members expiring in the next 7 days), members (add, edit, record payments from a member's profile), activities and payments.
- **Kiosk:** the member types their name, then taps Log-in or Log-out. A member with no active plan cannot log in.

A member gets a plan and an expiry date when a payment is recorded. Paying again before the plan ends counts as a renewal and continues from the old expiry date.

## Look at the database (optional)

In pgAdmin, register a new server with:

| Setting | Value |
|---|---|
| Host | `localhost` |
| Port | `5433` |
| Maintenance database | `gym_db` |
| Username | `gym_admin` |
| Password | `gym_admin_pass` |

Then open **Databases > gym_db > Schemas > public > Tables**. pgAdmin does not refresh by itself, so use the refresh button after making changes in the system.

## Database accounts and permissions

The website never connects as the database owner. It uses four limited accounts, chosen automatically from who is logged in (`backend/config/db.php`):

| Account | Used by | What it can do |
|---|---|---|
| `gym_login_user` | Login page | Run the login functions only |
| `gym_kiosk_user` | Check-in kiosk | Check in / out and look up a name. **No table access** |
| `gym_staff_user` | Staff pages | Read tables. Change data **only** through stored procedures |
| `gym_admin_user` | Admin pages | Staff rights, plus the staff and plan procedures |

- Nobody can `INSERT`, `UPDATE` or `DELETE` a table directly. Every change goes through a stored procedure (`sp_...`), which checks its inputs.
- Nobody can read the `password` columns. Only `fn_authenticate()` can.
- `PUBLIC` has no rights at all, and new functions are private until they are granted on purpose.
- The rules are in `database/06_roles_permissions.sql` (roles) and `database/18_grants.sql` (GRANT / REVOKE).
- To show it working, run `docs/roles_demo.sql` (every line marked `DENIED` is supposed to fail):

  ```
  docker cp docs/roles_demo.sql gym_postgres:/tmp/roles_demo.sql
  docker exec gym_postgres psql -U gym_admin -d gym_db -f /tmp/roles_demo.sql
  ```

Change the account passwords in `06_roles_permissions.sql` before real use. The website reads them from the environment variables `GYM_DB_PASS_LOGIN`, `GYM_DB_PASS_KIOSK`, `GYM_DB_PASS_STAFF` and `GYM_DB_PASS_ADMIN`. `GYM_DB_HOSTS` sets the database server list used for failover.

### Upgrading a database that already has data

The SQL files only run on a brand-new database. To move an existing database to the new accounts, test data and indexes, run these once on the primary, in this order (the standby copies everything through replication). The commands work in Windows PowerShell, macOS and Linux:

```
docker cp database/06_roles_permissions.sql gym_postgres:/tmp/06.sql
docker cp database/17_app_routines.sql gym_postgres:/tmp/17.sql
docker cp database/18_grants.sql gym_postgres:/tmp/18.sql
docker cp database/20_seed_1m.sql gym_postgres:/tmp/20.sql
docker cp database/21_indexes.sql gym_postgres:/tmp/21.sql

docker exec gym_postgres psql -U gym_admin -d gym_db -v ON_ERROR_STOP=1 -f /tmp/06.sql
docker exec gym_postgres psql -U gym_admin -d gym_db -v ON_ERROR_STOP=1 -f /tmp/17.sql
docker exec gym_postgres psql -U gym_admin -d gym_db -v ON_ERROR_STOP=1 -f /tmp/18.sql

docker exec gym_postgres psql -U gym_admin -d gym_db -c "TRUNCATE attendance RESTART IDENTITY"
docker exec gym_postgres psql -U gym_admin -d gym_db -v ON_ERROR_STOP=1 -f /tmp/20.sql
docker exec gym_postgres psql -U gym_admin -d gym_db -v ON_ERROR_STOP=1 -f /tmp/21.sql
```

- The `TRUNCATE` removes the old attendance rows (all on Maria), so the new 1,000,000 rows can be spread across the 5 members. Skip it if you want to keep the attendance you have.
- Loading takes about 10 seconds. On a standby, the same rows and indexes arrive through replication.
- `NOTICE` lines are harmless; there should be no `ERROR`.
- The old `database/14_seed_1m.sql` is replaced by a comment-only stub and can be deleted.

## Test data and indexes

`database/20_seed_1m.sql` fills the database with test data, using `generate_series()`:

| Member | Membership | Use it to demo |
|---|---|---|
| M-0001 Maria Santos | active | kiosk check-in |
| M-0002 Juan Dela Cruz | active | kiosk check-in |
| M-0003 Ana Reyes | active | kiosk check-in |
| M-0004 Carlo Mendoza | active | kiosk check-in |
| M-0005 Liza Garcia | **expired** | the kiosk "membership expired" message |

- Every member has 12 monthly memberships and payments.
- **1,000,000 attendance rows** are spread across the 5 members (about 200,000 each) over the past year. Today is left empty, so everybody can check in right away.
- Running the file again is safe: members and history are only added when missing, and attendance is only loaded when the table is empty.

`database/21_indexes.sql` adds the indexes. Each one is named for the query it speeds up:

| Index | Speeds up |
|---|---|
| `idx_attendance_check_in` | Activities page (newest first), "visits today", date ranges |
| `idx_attendance_member_check_in` | One member's visits (also the foreign key) |
| `idx_attendance_open` | Kiosk "already inside?" check, check-out, the sweep that closes old open visits (only open rows, so it stays tiny) |
| `idx_attendance_check_in_time`, `idx_attendance_check_out_time` | Searching the Activities page for a whole time like `3:05 PM` |
| `idx_membership_member_expiration` | "Latest membership of this member" (kiosk, member list, profile) |
| `idx_payment_membership`, `idx_payment_datetime` | Payment history and the payments lists |
| `idx_activity_log_logged_at`, `idx_activity_log_staff_type` | Audit log and the staff last-login column |

The Activities page search runs in the database (`fn_search_attendance` and `fn_count_attendance`). A name, member code, whole date (`12-13-2026`) or whole time (`3:05 PM`) is answered through an index. A partial time such as `3:0` has to read every row, because no ordinary index can match the middle of a text, so it takes a few seconds on 1,000,000 rows.

To show the difference live (it drops the indexes inside a transaction and rolls back, so nothing is lost):

```
docker cp docs/index_demo.sql gym_postgres:/tmp/index_demo.sql
docker exec gym_postgres psql -U gym_admin -d gym_db -f /tmp/index_demo.sql
```

## Project structure

```
SAD-gym/
  backend/          PHP database connection (config) and JSON API (api)
  database/         SQL files, run in order on the first start
  docs/             demo scripts (roles_demo.sql, index_demo.sql)
  frontend/
    admin/          admin pages
    staff/          staff pages
    actions/        files that save forms (members, payments, staff, plans, kiosk)
    includes/       shared header, footer, login check
    assets/         CSS, JavaScript, images
    login.php, logout.php, kiosk.php, kiosk-welcome.php
  docker-compose.yml
```

## Everyday commands

| What | Command |
|---|---|
| Start | `docker compose up` |
| Start and rebuild | `docker compose up --build` |
| Stop | press `Ctrl + C` in the terminal, or run `docker compose down` |
| Reset the database to the starting data | `docker compose down -v`, then `docker compose up --build` |

`docker compose down -v` **deletes all members, payments and staff you entered.** The database SQL files only run on a brand-new database, so use it after pulling changes to the `database` folder (only before you have real data).

## Troubleshooting

- **"Failed to connect to the docker API":** Docker Desktop is not running. Open it and wait for it to start.
- **404 Not Found:** use `http://localhost:8080/...`, not a Live Server address such as `127.0.0.1:5500`.
- **"Port is already in use":** another program uses port 8080 or 5433. Change the left-hand number in `docker-compose.yml` (for example `"8081:80"`).
- **A change doesn't show up:** press `Ctrl + F5` in the browser.
- **Too many redirects:** clear the site's cookies, or open `http://localhost:8080/logout.php`.

## Before using this for real

This project is set up for learning and local use. Before putting it online:

- Change the default admin and staff passwords.
- Move the database passwords out of `docker-compose.yml` and `backend/config/db.php` into a private `.env` file (already ignored by git).
- Change the passwords of the four limited database accounts (the website no longer uses `gym_admin`).
- Serve it over HTTPS.

## License

MIT. See the `LICENSE` file.