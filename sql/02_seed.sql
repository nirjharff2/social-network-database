BEGIN;
SET LOCAL search_path TO social, pg_catalog;
SET LOCAL TIME ZONE 'UTC';

INSERT INTO users (username, email, created_at) VALUES
    ('amina', 'amina@example.test', '2026-01-10 09:00'),
    ('rafi',  'rafi@example.test',  '2026-01-10 09:30'),
    ('lina',  'lina@example.test',  '2026-01-10 10:00'),
    ('noah',  'noah@example.test',  '2026-01-10 10:30'),
    ('priya', 'priya@example.test', '2026-01-10 11:00');

INSERT INTO profiles (user_id, display_name, bio)
SELECT u.id, fixture.display_name, fixture.bio
FROM (VALUES
    ('amina', 'Amina Rahman', 'Weekend walks and balcony gardening.'),
    ('rafi',  'Rafi Ahmed',   'Mapping local walking routes.'),
    ('lina',  'Lina Chowdhury', 'Learning to grow herbs from seed.'),
    ('noah',  'Noah Park', 'Looking for quiet trails.')
) AS fixture(username, display_name, bio)
JOIN users AS u USING (username);

INSERT INTO follows (follower_id, followed_id, created_at)
SELECT follower.id, followed.id, '2026-01-11 09:00'::timestamptz
FROM (VALUES
    ('amina', 'rafi'), ('amina', 'lina'), ('rafi', 'amina'),
    ('lina', 'priya'), ('noah', 'rafi')
) AS fixture(follower_name, followed_name)
JOIN users AS follower ON follower.username = fixture.follower_name
JOIN users AS followed ON followed.username = fixture.followed_name;

INSERT INTO posts (author_id, body, visibility, created_at)
SELECT u.id, fixture.body, fixture.visibility::post_visibility, fixture.created_at::timestamptz
FROM (VALUES
    ('amina', 'A small balcony herb garden is finally taking shape.', 'public', '2026-01-12 08:00'),
    ('rafi', 'Sharing my first photo walk checklist.', 'public', '2026-01-12 12:00'),
    ('lina', 'Three beginner-friendly tips for growing mint.', 'public', '2026-01-13 09:00'),
    ('rafi', 'I mapped a shaded walking route by the river.', 'followers', '2026-01-14 09:00'),
    ('noah', 'I found a quiet trail near the old bridge.', 'public', '2026-01-14 16:00'),
    ('lina', 'Our neighborhood seed swap is on Saturday.', 'followers', '2026-01-15 08:30'),
    ('amina', 'Notes for my next weekend hike.', 'private', '2026-01-15 18:00'),
    ('priya', 'Working on a draft for the community garden newsletter.', 'private', '2026-01-15 18:00')
) AS fixture(username, body, visibility, created_at)
JOIN users AS u USING (username);

INSERT INTO comments (post_id, author_id, body, created_at)
SELECT p.id, u.id, fixture.body, fixture.created_at::timestamptz
FROM (VALUES
    ('I mapped a shaded walking route by the river.', 'amina', 'Is the river path open early?', '2026-01-14 09:10'),
    ('I mapped a shaded walking route by the river.', 'noah', 'The section near the bridge is lovely.', '2026-01-14 16:30'),
    ('Three beginner-friendly tips for growing mint.', 'priya', 'Keeping mint in its own pot helped me.', '2026-01-13 10:00')
) AS fixture(post_body, username, body, created_at)
JOIN posts AS p ON p.body = fixture.post_body
JOIN users AS u USING (username);

INSERT INTO comments (post_id, author_id, parent_comment_id, body, created_at)
SELECT parent.post_id, u.id, parent.id, 'Yes, the east gate opens at 7 am.', '2026-01-14 09:20'
FROM comments AS parent
CROSS JOIN users AS u
WHERE parent.body = 'Is the river path open early?' AND u.username = 'rafi';

INSERT INTO comments (post_id, author_id, parent_comment_id, body, created_at)
SELECT parent.post_id, u.id, parent.id, 'Thanks! I will try it this weekend.', '2026-01-14 09:30'
FROM comments AS parent
CROSS JOIN users AS u
WHERE parent.body = 'Yes, the east gate opens at 7 am.' AND u.username = 'amina';

INSERT INTO post_reactions (post_id, user_id, kind, created_at)
SELECT p.id, u.id, fixture.kind::reaction_kind, '2026-01-16 09:00'::timestamptz
FROM (VALUES
    ('I mapped a shaded walking route by the river.', 'amina', 'love'),
    ('I mapped a shaded walking route by the river.', 'noah', 'like'),
    ('Three beginner-friendly tips for growing mint.', 'amina', 'like'),
    ('Three beginner-friendly tips for growing mint.', 'priya', 'celebrate'),
    ('A small balcony herb garden is finally taking shape.', 'rafi', 'celebrate')
) AS fixture(post_body, username, kind)
JOIN posts AS p ON p.body = fixture.post_body
JOIN users AS u USING (username);

INSERT INTO comment_reactions (comment_id, user_id, kind, created_at)
SELECT c.id, u.id, 'like', '2026-01-16 09:00'
FROM comments AS c
CROSS JOIN users AS u
WHERE c.body = 'Yes, the east gate opens at 7 am.' AND u.username = 'amina';

INSERT INTO bookmarks (user_id, post_id, created_at)
SELECT u.id, p.id, fixture.created_at::timestamptz
FROM (VALUES
    ('amina', 'I mapped a shaded walking route by the river.', '2026-01-15 19:00'),
    ('amina', 'Three beginner-friendly tips for growing mint.', '2026-01-16 10:00'),
    ('rafi', 'A small balcony herb garden is finally taking shape.', '2026-01-15 20:00'),
    ('noah', 'I mapped a shaded walking route by the river.', '2026-01-16 12:00')
) AS fixture(username, post_body, created_at)
JOIN users AS u USING (username)
JOIN posts AS p ON p.body = fixture.post_body;

INSERT INTO hashtags (name) VALUES ('gardening'), ('herbs'), ('walking'), ('photography');

INSERT INTO post_hashtags (post_id, hashtag_id)
SELECT p.id, h.id
FROM (VALUES
    ('A small balcony herb garden is finally taking shape.', 'gardening'),
    ('A small balcony herb garden is finally taking shape.', 'herbs'),
    ('Sharing my first photo walk checklist.', 'photography'),
    ('Sharing my first photo walk checklist.', 'walking'),
    ('Three beginner-friendly tips for growing mint.', 'herbs'),
    ('I mapped a shaded walking route by the river.', 'walking'),
    ('I found a quiet trail near the old bridge.', 'walking'),
    ('Our neighborhood seed swap is on Saturday.', 'gardening'),
    ('Notes for my next weekend hike.', 'walking')
) AS fixture(post_body, tag_name)
JOIN posts AS p ON p.body = fixture.post_body
JOIN hashtags AS h ON h.name = fixture.tag_name;

INSERT INTO direct_messages (sender_id, recipient_id, body, sent_at, read_at)
SELECT sender.id, recipient.id, fixture.body, fixture.sent_at::timestamptz, fixture.read_at::timestamptz
FROM (VALUES
    ('rafi', 'amina', 'I sent you the route map.', '2026-01-14 10:00', '2026-01-14 10:05'),
    ('amina', 'rafi', 'Got it, thanks!', '2026-01-14 10:06', NULL),
    ('rafi', 'amina', 'The updated map marks the east gate.', '2026-01-15 09:00', NULL),
    ('lina', 'amina', 'I can bring extra mint cuttings.', '2026-01-15 09:00', NULL),
    ('priya', 'noah', 'I found the trail guide.', '2026-01-16 09:00', NULL)
) AS fixture(sender_name, recipient_name, body, sent_at, read_at)
JOIN users AS sender ON sender.username = fixture.sender_name
JOIN users AS recipient ON recipient.username = fixture.recipient_name;

COMMIT;
