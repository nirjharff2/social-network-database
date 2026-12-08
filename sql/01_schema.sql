BEGIN;

CREATE SCHEMA social;
SET LOCAL search_path TO social, pg_catalog;

CREATE TYPE post_visibility AS ENUM ('public', 'followers', 'private');
CREATE TYPE reaction_kind AS ENUM ('like', 'love', 'celebrate');

CREATE TABLE users (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username text NOT NULL UNIQUE,
    email text NOT NULL UNIQUE,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT username_format CHECK (username ~ '^[a-z][a-z0-9_]{2,29}$'),
    CONSTRAINT email_format CHECK (
        email = lower(email) AND email ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'
    )
);

CREATE TABLE profiles (
    user_id bigint PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    display_name text NOT NULL,
    bio text NOT NULL DEFAULT '',
    avatar_url text,
    CONSTRAINT display_name_valid CHECK (
        display_name ~ '[^[:space:]]' AND char_length(display_name) <= 80
    ),
    CONSTRAINT bio_length CHECK (char_length(bio) <= 500)
);

CREATE TABLE follows (
    follower_id bigint REFERENCES users(id) ON DELETE CASCADE,
    followed_id bigint REFERENCES users(id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (follower_id, followed_id),
    CONSTRAINT follows_distinct_users CHECK (follower_id <> followed_id)
);

CREATE TABLE posts (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    author_id bigint NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body text NOT NULL,
    visibility post_visibility NOT NULL DEFAULT 'public',
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT post_body_valid CHECK (body ~ '[^[:space:]]' AND char_length(body) <= 5000)
);

CREATE TABLE comments (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    post_id bigint NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    author_id bigint NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    parent_comment_id bigint,
    body text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (post_id, id),
    CONSTRAINT comments_parent_same_post
        FOREIGN KEY (post_id, parent_comment_id)
        REFERENCES comments(post_id, id) ON DELETE CASCADE,
    CONSTRAINT comments_parent_precedes_reply CHECK (parent_comment_id < id),
    CONSTRAINT comment_body_valid CHECK (body ~ '[^[:space:]]' AND char_length(body) <= 2000)
);

CREATE TABLE post_reactions (
    post_id bigint REFERENCES posts(id) ON DELETE CASCADE,
    user_id bigint REFERENCES users(id) ON DELETE CASCADE,
    kind reaction_kind NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (post_id, user_id)
);

CREATE TABLE comment_reactions (
    comment_id bigint REFERENCES comments(id) ON DELETE CASCADE,
    user_id bigint REFERENCES users(id) ON DELETE CASCADE,
    kind reaction_kind NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (comment_id, user_id)
);

CREATE TABLE bookmarks (
    user_id bigint REFERENCES users(id) ON DELETE CASCADE,
    post_id bigint REFERENCES posts(id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, post_id)
);

CREATE TABLE hashtags (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE,
    CONSTRAINT hashtag_format CHECK (name ~ '^[a-z0-9_]{1,50}$')
);

CREATE TABLE post_hashtags (
    post_id bigint REFERENCES posts(id) ON DELETE CASCADE,
    hashtag_id bigint REFERENCES hashtags(id) ON DELETE CASCADE,
    PRIMARY KEY (post_id, hashtag_id)
);

CREATE TABLE direct_messages (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sender_id bigint NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    recipient_id bigint NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body text NOT NULL,
    sent_at timestamptz NOT NULL DEFAULT now(),
    read_at timestamptz,
    CONSTRAINT messages_distinct_users CHECK (sender_id <> recipient_id),
    CONSTRAINT message_body_valid CHECK (body ~ '[^[:space:]]' AND char_length(body) <= 5000),
    CONSTRAINT message_read_after_send CHECK (read_at >= sent_at)
);

CREATE INDEX follows_by_followed_idx ON follows (followed_id, follower_id);
CREATE INDEX posts_by_author_idx ON posts (author_id, created_at DESC, id DESC);
CREATE INDEX posts_public_timeline_idx ON posts (created_at DESC, id DESC)
    WHERE visibility = 'public';
CREATE INDEX comments_by_parent_idx ON comments (post_id, parent_comment_id, id);
CREATE INDEX comments_by_author_idx ON comments (author_id);
CREATE INDEX post_reactions_by_user_idx ON post_reactions (user_id);
CREATE INDEX comment_reactions_by_user_idx ON comment_reactions (user_id);
CREATE INDEX bookmarks_by_user_time_idx ON bookmarks (user_id, created_at DESC, post_id DESC);
CREATE INDEX bookmarks_by_post_idx ON bookmarks (post_id);
CREATE INDEX post_hashtags_by_tag_idx ON post_hashtags (hashtag_id, post_id);
CREATE INDEX messages_by_sender_idx ON direct_messages (sender_id);
CREATE INDEX messages_by_recipient_idx ON direct_messages (recipient_id);
CREATE INDEX messages_thread_idx ON direct_messages (
    least(sender_id, recipient_id), greatest(sender_id, recipient_id), sent_at DESC, id DESC
);
CREATE INDEX messages_unread_inbox_idx ON direct_messages (recipient_id, sent_at DESC, id DESC)
    WHERE read_at IS NULL;

CREATE FUNCTION social.visible_posts(viewer_id bigint)
RETURNS SETOF social.posts
LANGUAGE sql
STABLE
AS $$
    SELECT post.*
    FROM social.posts AS post
    WHERE post.visibility = 'public'
       OR post.author_id = viewer_id
       OR (
           post.visibility = 'followers'
           AND EXISTS (
               SELECT 1
               FROM social.follows AS follow
               WHERE follow.follower_id = viewer_id
                 AND follow.followed_id = post.author_id
           )
       );
$$;

COMMENT ON FUNCTION social.visible_posts(bigint) IS
    'Returns posts visible to an authenticated viewer or public posts when viewer_id is NULL.';

COMMIT;
