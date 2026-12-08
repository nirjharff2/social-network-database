# Entity relationship diagram

```mermaid
erDiagram
    USERS ||--o| PROFILES : has
    USERS ||--o{ FOLLOWS : follows
    USERS ||--o{ FOLLOWS : is-followed
    USERS ||..o{ POSTS : writes
    USERS ||..o{ COMMENTS : writes
    USERS ||--o{ POST_REACTIONS : reacts
    USERS ||--o{ COMMENT_REACTIONS : reacts
    USERS ||--o{ BOOKMARKS : saves
    USERS ||..o{ DIRECT_MESSAGES : sends
    USERS ||..o{ DIRECT_MESSAGES : receives
    POSTS ||..o{ COMMENTS : has
    COMMENTS |o..o{ COMMENTS : parent-of
    POSTS ||--o{ POST_REACTIONS : receives
    COMMENTS ||--o{ COMMENT_REACTIONS : receives
    POSTS ||--o{ BOOKMARKS : appears-in
    POSTS ||--o{ POST_HASHTAGS : tagged-with
    HASHTAGS ||--o{ POST_HASHTAGS : labels

    USERS {
        bigint id PK
        text username UK
        text email UK
        timestamptz created_at
    }
    PROFILES {
        bigint user_id PK, FK
        text display_name
        text bio
        text avatar_url "optional"
    }
    FOLLOWS {
        bigint follower_id PK, FK
        bigint followed_id PK, FK
        timestamptz created_at
    }
    POSTS {
        bigint id PK
        bigint author_id FK
        text body
        post_visibility visibility
        timestamptz created_at
    }
    COMMENTS {
        bigint id PK
        bigint post_id FK "also part of the parent foreign key"
        bigint author_id FK
        bigint parent_comment_id FK "optional"
        text body
        timestamptz created_at
    }
    POST_REACTIONS {
        bigint post_id PK, FK
        bigint user_id PK, FK
        reaction_kind kind
        timestamptz created_at
    }
    COMMENT_REACTIONS {
        bigint comment_id PK, FK
        bigint user_id PK, FK
        reaction_kind kind
        timestamptz created_at
    }
    BOOKMARKS {
        bigint user_id PK, FK
        bigint post_id PK, FK
        timestamptz created_at
    }
    HASHTAGS {
        bigint id PK
        text name UK
    }
    POST_HASHTAGS {
        bigint post_id PK, FK
        bigint hashtag_id PK, FK
    }
    DIRECT_MESSAGES {
        bigint id PK
        bigint sender_id FK
        bigint recipient_id FK
        text body
        timestamptz sent_at
        timestamptz read_at "optional"
    }
```

`PK` marks primary key columns, `FK` marks foreign key columns, and `UK` marks unique keys. Multiple `PK` columns in one table form a composite key. Solid lines indicate that the foreign key is part of the child table's primary key.

## Relationship rules

| Relationship | Rule |
| --- | --- |
| Users and profiles | An account may have one profile, keyed by the account ID. |
| Users and follows | A directed pair records one follow. Both users must exist and the pair must contain distinct users. |
| Posts and comments | Each comment belongs to one post. A reply references an existing comment on the same post through the composite foreign key `(post_id, parent_comment_id)`. |
| Post and comment reactions | Each user can have one reaction per post and one per comment. The allowed values are `like`, `love`, and `celebrate`. |
| Users and bookmarks | A user can bookmark a post once. Bookmarks are retrieved for their owner. |
| Posts and hashtags | A tag can label many posts and a post can have many tags. Each assignment is unique. |
| Users and direct messages | Each message has one sender and one recipient. A null `read_at` means the recipient has yet to read it. |

## Visibility and deletion

| Post visibility | Who can view |
| --- | --- |
| `public` | Anyone, including anonymous readers |
| `followers` | The author and accounts currently following the author |
| `private` | The author |

`social.visible_posts(viewer_id)` implements the visibility rules. The example feed narrows those results to the viewer and the accounts they follow. Public discovery passes `NULL` as the viewer. Comment threads, engagement counts, and bookmarks join against visible posts. A bookmark can persist after the viewer unfollows the author, and the read query hides it while the post is inaccessible.

A comment's parent ID must be smaller than its own ID. This prevents cycles and means imported comments must keep that ID ordering. Deleting a parent comment removes its reply subtree. Deleting an account cascades to its profile, follows, posts, comments and their reply subtrees, reactions, bookmarks, and messages it sent or received. Deleting a post removes its comments, reactions, bookmarks, and hashtag assignments. Hashtags can exist independently.

The tables store a single fact per row. Composite keys enforce uniqueness in relationship tables, and the queries calculate engagement totals from source rows. Indexes support author timelines, public discovery, comment traversal, hashtag lookups, bookmark recency, and direct-message retrieval.
