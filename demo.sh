#!/usr/bin/env bash
# Live demo: why users -> posts/comments is a dotted line (non-identifying)
# and users -> reactions/bookmarks/follows/profiles is a solid line (identifying).
#
# Usage:  ./demo.sh            (pauses after each step; press Enter to continue)
#         ./demo.sh --no-pause (runs straight through)
#
# Every write runs inside BEGIN ... ROLLBACK, so the sample data is never changed.

set -u
cd "$(dirname "$0")"

PAUSE=1
[ "${1:-}" = "--no-pause" ] && PAUSE=0

B=$'\033[1;97m'   # bold bright white
D=$'\033[0;37m'   # dim, for SQL
R=$'\033[0m'

say()   { printf '%s%s%s\n' "$B" "$*" "$R"; }
title() { printf '\n%s══════════════════════════════════════════════════════════════%s\n' "$B" "$R"
          say "$*"
          printf '%s══════════════════════════════════════════════════════════════%s\n' "$B" "$R"; }
pause() { [ "$PAUSE" = 1 ] && { printf '\n%s▶ Press Enter to continue...%s' "$B" "$R"; read -r _; }; }

# Show the SQL, then run it in its own psql session.
run_sql() {
    printf '\n%s%s%s\n\n' "$D" "$1" "$R"
    printf '%s\n' "$1" | docker compose exec -T db \
        psql -X -q -U social -d social_network -v ON_ERROR_STOP=0 -P pager=off 2>&1
}

title "STEP 0  Start the database"
say "We start PostgreSQL in Docker and load the schema and sample data."
docker compose up -d --wait --build >/dev/null 2>&1 \
    || { say "Could not start the database. Run: docker compose up -d --wait --build"; exit 1; }
say "✓ Database is running."
pause

title "STEP 1  Look at every table's primary key"
say "The line style in the ERD comes from the primary key."
say "Check where user columns appear inside the key."
run_sql "SELECT conrelid::regclass AS table_name,
       pg_get_constraintdef(oid) AS primary_key
FROM pg_constraint
WHERE contype = 'p' AND connamespace = 'social'::regnamespace
ORDER BY 1;"
say "posts, comments, direct_messages  →  PRIMARY KEY (id)          →  DOTTED line"
say "post_reactions, bookmarks, ...    →  PRIMARY KEY (..., user_id) →  SOLID line"
pause

title "STEP 2  Dotted line: a post has its OWN identity"
say "author_id is a normal column, so one user can write the same text twice."
say "Each post just gets a new id. Both inserts succeed."
run_sql "BEGIN;
INSERT INTO social.posts (author_id, body)
SELECT id, 'Hello world' FROM social.users WHERE username = 'amina'
RETURNING id, author_id, body;
INSERT INTO social.posts (author_id, body)
SELECT id, 'Hello world' FROM social.users WHERE username = 'amina'
RETURNING id, author_id, body;
ROLLBACK;"
say "✓ Two rows, same author, different ids: the user is NOT part of the post's key."
pause

title "STEP 3  Solid line: a reaction IS the (post, user) pair"
say "Amina already reacted 'love' to Rafi's river-route post."
say "Now she tries to react again. The primary key (post_id, user_id) refuses it."
run_sql "BEGIN;
INSERT INTO social.post_reactions (post_id, user_id, kind)
SELECT p.id, u.id, 'like'
FROM social.posts AS p, social.users AS u
WHERE p.body = 'I mapped a shaded walking route by the river.'
  AND u.username = 'amina';
ROLLBACK;"
say "✗ duplicate key on post_reactions_pkey: the user IS part of the reaction's key."
say "  That is what the solid line means: the row has no identity without its user."
pause

title "STEP 4  Same rule for follows"
say "Amina already follows Rafi. Following again is refused by the key."
run_sql "BEGIN;
INSERT INTO social.follows (follower_id, followed_id)
SELECT a.id, r.id FROM social.users a, social.users r
WHERE a.username = 'amina' AND r.username = 'rafi';
ROLLBACK;"
pause

title "STEP 5  Dotted does NOT mean optional"
say "A post without an author is still rejected: author_id is NOT NULL."
say "Dotted only means the user is not part of the KEY, not that it can be missing."
run_sql "BEGIN;
INSERT INTO social.posts (author_id, body) VALUES (NULL, 'Who wrote this?');
ROLLBACK;"
pause

title "SUMMARY"
say "DOTTED  users ··· posts / comments / direct_messages"
say "        The row has its own id. The user is a normal foreign key column."
say "        One user → many rows, even identical ones."
say ""
say "SOLID   users ─── profiles / follows / reactions / bookmarks"
say "        The user id is part of the primary key."
say "        The key itself guarantees one row per user (per post, per pair)."
say ""
say "All demo writes were rolled back. The sample data is unchanged."
