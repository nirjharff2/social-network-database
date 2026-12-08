# Social Network Database

A PostgreSQL 16 project for user profiles, follows, posts, threaded comments, reactions, bookmarks, hashtags, and one-to-one messages. The [entity relationship diagram and design notes](docs/erd.md) describe all 11 tables and their cardinalities.

## Quick start

Install Docker with Compose v2.17 or later, then run these commands from the repository root.

```sh
docker compose up -d --wait --build
docker compose exec -T db psql -X -U social -d social_network < sql/03_examples.sql
docker compose exec -T db psql -X -U social -d social_network < tests/verify.sql
```

Compose loads the schema and fictional sample data on the first start of a new volume. The database is available inside the container. Open an interactive SQL session with `docker compose exec db psql -X -U social -d social_network`.

Use `docker compose down` to stop the project and keep its data. To return a disposable demo to its initial state, `docker compose down -v` deletes its database volume. The next start recreates the sample data.

### Use an existing PostgreSQL server

Create an empty database that your PostgreSQL account owns. Set `DATABASE_URL` to your connection string and run the scripts in order.

```sh
psql -X -v ON_ERROR_STOP=1 "$DATABASE_URL" -f sql/01_schema.sql -f sql/02_seed.sql
psql -X "$DATABASE_URL" -f sql/03_examples.sql
psql -X "$DATABASE_URL" -f tests/verify.sql
```

Run just the first SQL file for a schema without fixtures. The examples and verification script expect the sample data. The verification script rolls back its test writes.

## Try the sample data

The default viewer is `amina` and the default message peer is `rafi`. Amina follows Rafi and Lina, so her feed includes their public and followers-only posts and her own private post. Public hashtag discovery shows only public posts. The examples also show a nested comment thread, engagement counts, bookmarks, message history, and an unread inbox.

To try a different perspective, pass both usernames to `psql`.

```sh
docker compose exec -T db psql -X -U social -d social_network \
  -v viewer=noah -v peer=priya < sql/03_examples.sql
```

## Repository contents

| File | Contents |
| --- | --- |
| [docs/erd.md](docs/erd.md) | Mermaid ERD, cardinalities, and relationship rules |
| [sql/01_schema.sql](sql/01_schema.sql) | Tables, keys, constraints, indexes, and the post visibility function |
| [sql/02_seed.sql](sql/02_seed.sql) | Five fictional accounts and sample rows across all tables |
| [sql/03_examples.sql](sql/03_examples.sql) | Seven runnable queries |
| [tests/verify.sql](tests/verify.sql) | Visibility, integrity, and cascade checks |
| [compose.yaml](compose.yaml) | Local PostgreSQL setup |

The SQL examples assume a trusted backend supplies the viewer ID. A production application would enforce authentication and authorization for reads and writes, including access to raw tables, direct messages, bookmarks, and account emails. The Compose credentials are for local development.
