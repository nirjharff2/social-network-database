\set ON_ERROR_STOP on
\pset pager off

\if :{?viewer}
\else
    \set viewer amina
\endif
\if :{?peer}
\else
    \set peer rafi
\endif

SET TIME ZONE 'UTC';
SELECT id AS viewer_id FROM social.users WHERE username = :'viewer' \gset
SELECT id AS peer_id FROM social.users WHERE username = :'peer' \gset

\echo '1. Home feed (most recent first)'
SELECT p.id, author.username, p.visibility, p.body, p.created_at
FROM social.visible_posts(:viewer_id) AS p
JOIN social.users AS author ON author.id = p.author_id
WHERE p.author_id = :viewer_id
   OR EXISTS (
       SELECT 1
       FROM social.follows AS f
       WHERE f.follower_id = :viewer_id AND f.followed_id = p.author_id
   )
ORDER BY p.created_at DESC, p.id DESC
LIMIT 10;

\echo '2. Public discovery by hashtag'
SELECT p.id, author.username, p.body
FROM social.hashtags AS h
JOIN social.post_hashtags AS tag ON tag.hashtag_id = h.id
JOIN social.visible_posts(NULL) AS p ON p.id = tag.post_id
JOIN social.users AS author ON author.id = p.author_id
WHERE h.name = 'walking'
ORDER BY p.created_at DESC, p.id DESC
LIMIT 10;

\echo '3. Threaded comments on the river route, when visible to the viewer'
WITH RECURSIVE thread AS (
    SELECT c.id, c.post_id, c.author_id, c.body, ARRAY[c.id] AS path, 0 AS depth
    FROM social.comments AS c
    JOIN social.visible_posts(:viewer_id) AS p ON p.id = c.post_id
    WHERE c.parent_comment_id IS NULL
      AND p.body = 'I mapped a shaded walking route by the river.'
    UNION ALL
    SELECT c.id, c.post_id, c.author_id, c.body, t.path || c.id, t.depth + 1
    FROM thread AS t
    JOIN social.comments AS c ON c.post_id = t.post_id AND c.parent_comment_id = t.id
)
SELECT t.id, t.depth, u.username, t.body
FROM thread AS t
JOIN social.users AS u ON u.id = t.author_id
ORDER BY t.path;

\echo '4. Engagement on posts visible to the viewer'
WITH comment_counts AS (
    SELECT post_id, count(*) AS comments
    FROM social.comments
    GROUP BY post_id
),
reaction_counts AS (
    SELECT post_id, count(*) AS reactions
    FROM social.post_reactions
    GROUP BY post_id
)
SELECT p.id, u.username, p.body,
       coalesce(c.comments, 0) AS comments, coalesce(r.reactions, 0) AS reactions
FROM social.visible_posts(:viewer_id) AS p
JOIN social.users AS u ON u.id = p.author_id
LEFT JOIN comment_counts AS c ON c.post_id = p.id
LEFT JOIN reaction_counts AS r ON r.post_id = p.id
ORDER BY reactions DESC, comments DESC, p.id
LIMIT 10;

\echo '5. Visible bookmarks'
SELECT p.id, u.username, p.body, b.created_at AS bookmarked_at
FROM social.bookmarks AS b
JOIN social.visible_posts(:viewer_id) AS p ON p.id = b.post_id
JOIN social.users AS u ON u.id = p.author_id
WHERE b.user_id = :viewer_id
ORDER BY b.created_at DESC, b.post_id DESC
LIMIT 10;

\echo '6. Direct-message history with the selected peer'
SELECT m.id, sender.username AS sender, m.body, m.sent_at, m.read_at
FROM social.direct_messages AS m
JOIN social.users AS sender ON sender.id = m.sender_id
WHERE least(m.sender_id, m.recipient_id) = least(:viewer_id, :peer_id)
  AND greatest(m.sender_id, m.recipient_id) = greatest(:viewer_id, :peer_id)
ORDER BY m.sent_at DESC, m.id DESC
LIMIT 20;

\echo '7. Unread inbox for the viewer'
SELECT m.id, sender.username AS sender, m.body, m.sent_at
FROM social.direct_messages AS m
JOIN social.users AS sender ON sender.id = m.sender_id
WHERE m.recipient_id = :viewer_id AND m.read_at IS NULL
ORDER BY m.sent_at DESC, m.id DESC
LIMIT 20;
