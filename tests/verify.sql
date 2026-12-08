\set ON_ERROR_STOP on

BEGIN;
SET LOCAL search_path TO social, pg_catalog;
SET LOCAL plpgsql.check_asserts TO on;

DO $$
DECLARE
    amina bigint := (SELECT id FROM users WHERE username = 'amina');
    rafi bigint := (SELECT id FROM users WHERE username = 'rafi');
    lina bigint := (SELECT id FROM users WHERE username = 'lina');
    route bigint := (SELECT id FROM posts WHERE body = 'I mapped a shaded walking route by the river.');
    mint bigint := (SELECT id FROM posts WHERE body = 'Three beginner-friendly tips for growing mint.');
BEGIN
    ASSERT (SELECT count(*) FROM visible_posts(NULL)) = 4, 'anonymous discovery should show four posts';
    ASSERT NOT EXISTS (
        SELECT 1 FROM visible_posts(NULL) WHERE visibility <> 'public'
    ), 'anonymous discovery exposed a restricted post';
    ASSERT EXISTS (
        SELECT 1 FROM visible_posts(amina) WHERE id = route
    ), 'a follower should see the route';
    ASSERT NOT EXISTS (
        SELECT 1 FROM visible_posts(lina) WHERE id = route
    ), 'a non-follower saw the route';
    ASSERT EXISTS (
        SELECT 1 FROM visible_posts(rafi) WHERE id = route
    ), 'the author should see their followers-only post';
    ASSERT (SELECT count(*) FROM visible_posts(amina) WHERE visibility = 'private') = 1,
        'Amina should see exactly one private post';
    ASSERT NOT EXISTS (
        SELECT 1 FROM visible_posts(amina) WHERE visibility = 'private' AND author_id <> amina
    ), 'a viewer saw another account''s private post';

    ASSERT EXISTS (
        SELECT 1 FROM bookmarks AS b
        JOIN visible_posts(amina) AS p ON p.id = b.post_id
        WHERE b.user_id = amina AND p.id = route
    ), 'the route bookmark should be visible before unfollowing';

    DELETE FROM follows WHERE follower_id = amina AND followed_id = rafi;

    ASSERT EXISTS (
        SELECT 1 FROM bookmarks WHERE user_id = amina AND post_id = route
    ), 'unfollowing should retain the bookmark';
    ASSERT NOT EXISTS (
        SELECT 1 FROM bookmarks AS b
        JOIN visible_posts(amina) AS p ON p.id = b.post_id
        WHERE b.user_id = amina AND p.id = route
    ), 'an inaccessible bookmark appeared after unfollowing';
    ASSERT EXISTS (
        SELECT 1 FROM bookmarks AS b
        JOIN visible_posts(amina) AS p ON p.id = b.post_id
        WHERE b.user_id = amina AND p.id = mint
    ), 'the public bookmark should still be visible';
END
$$;

DO $$
DECLARE
    amina bigint := (SELECT id FROM users WHERE username = 'amina');
    rafi bigint := (SELECT id FROM users WHERE username = 'rafi');
    route bigint := (SELECT id FROM posts WHERE body = 'I mapped a shaded walking route by the river.');
    mint bigint := (SELECT id FROM posts WHERE body = 'Three beginner-friendly tips for growing mint.');
    route_root bigint := (SELECT id FROM comments WHERE post_id = route AND body = 'Is the river path open early?');
BEGIN
    BEGIN
        INSERT INTO follows (follower_id, followed_id) VALUES (amina, amina);
        RAISE EXCEPTION 'self-follow accepted';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO follows (follower_id, followed_id) VALUES (rafi, amina);
        RAISE EXCEPTION 'duplicate follow accepted';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO posts (author_id, body) VALUES (-1, 'Unknown author');
        RAISE EXCEPTION 'post with missing author accepted';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO posts (author_id, body) VALUES (amina, E' \t\n');
        RAISE EXCEPTION 'blank post accepted';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO comments (post_id, author_id, parent_comment_id, body)
        VALUES (mint, amina, route_root, 'Reply in the wrong thread');
        RAISE EXCEPTION 'cross-post reply accepted';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        UPDATE comments SET parent_comment_id = id WHERE id = route_root;
        RAISE EXCEPTION 'self-parenting comment accepted';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO post_reactions (post_id, user_id, kind) VALUES (route, amina, 'like');
        RAISE EXCEPTION 'duplicate reaction accepted';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO bookmarks (user_id, post_id) VALUES (amina, route);
        RAISE EXCEPTION 'duplicate bookmark accepted';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO direct_messages (sender_id, recipient_id, body)
        VALUES (amina, amina, 'Self-message');
        RAISE EXCEPTION 'self-message accepted';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO direct_messages (sender_id, recipient_id, body, sent_at, read_at)
        VALUES (amina, rafi, 'Invalid read timestamp', now(), now() - interval '1 minute');
        RAISE EXCEPTION 'message marked read before sending accepted';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;
END
$$;

DO $$
DECLARE
    amina bigint := (SELECT id FROM users WHERE username = 'amina');
    rafi bigint := (SELECT id FROM users WHERE username = 'rafi');
    route bigint := (SELECT id FROM posts WHERE body = 'I mapped a shaded walking route by the river.');
    route_root bigint := (SELECT id FROM comments WHERE post_id = route AND body = 'Is the river path open early?');
    route_reply bigint := (SELECT id FROM comments WHERE post_id = route AND parent_comment_id = route_root);
BEGIN
    ASSERT (SELECT count(*) FROM direct_messages WHERE recipient_id = amina AND read_at IS NULL) = 2,
        'Amina should have two unread incoming messages';
    ASSERT (SELECT count(*) FROM direct_messages
            WHERE least(sender_id, recipient_id) = least(amina, rafi)
              AND greatest(sender_id, recipient_id) = greatest(amina, rafi)) = 3,
        'the Amina and Rafi thread should include both directions';

    DELETE FROM comments WHERE id = route_root;
    ASSERT (SELECT count(*) FROM comments WHERE post_id = route) = 1,
        'deleting a root should remove its replies and retain other roots';
    ASSERT NOT EXISTS (
        SELECT 1 FROM comment_reactions WHERE comment_id = route_reply
    ), 'a deleted reply left behind a reaction';

    DELETE FROM users WHERE id = rafi;
    ASSERT NOT EXISTS (
        SELECT 1 FROM profiles WHERE user_id = rafi
    ), 'a deleted account left behind its profile';
    ASSERT NOT EXISTS (
        SELECT 1 FROM follows WHERE follower_id = rafi OR followed_id = rafi
    ), 'a deleted account left behind a follow';
    ASSERT NOT EXISTS (
        SELECT 1 FROM posts WHERE author_id = rafi
    ), 'a deleted account left behind a post';
    ASSERT NOT EXISTS (
        SELECT 1 FROM comments WHERE post_id = route
    ), 'a deleted post left behind a comment';
    ASSERT NOT EXISTS (
        SELECT 1 FROM post_reactions WHERE post_id = route
    ), 'a deleted post left behind a reaction';
    ASSERT NOT EXISTS (
        SELECT 1 FROM bookmarks WHERE post_id = route
    ), 'a deleted post left behind a bookmark';
    ASSERT NOT EXISTS (
        SELECT 1 FROM post_hashtags WHERE post_id = route
    ), 'a deleted post left behind a tag assignment';
    ASSERT EXISTS (
        SELECT 1 FROM hashtags WHERE name = 'walking'
    ), 'deleting a tagged post should retain the tag';
    ASSERT NOT EXISTS (
        SELECT 1 FROM direct_messages WHERE sender_id = rafi OR recipient_id = rafi
    ), 'a deleted account left behind a direct message';
END
$$;

ROLLBACK;
\echo 'Database checks passed.'
