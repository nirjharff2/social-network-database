# Prompt: 4-slide presentation for "Social Network Database"

Copy everything below the line into Astra 6.3.

---

Create a **4-slide, 16:9 presentation** about an open-source project called **Social Network Database**: a PostgreSQL 16 schema that models the core of a social app (profiles, follows, posts, threaded comments, reactions, bookmarks, hashtags and one-to-one direct messages), with sample data, example queries and an automated test script. The audience is developers and technical reviewers. The deck should feel like a premium product launch: dark, cinematic, polished, with deliberate animation on every element. Nothing should just appear; everything enters with intent.

## Visual identity (apply to all slides)

- **Theme:** dark "midnight database" look. Background is a deep navy-to-black radial gradient (#0B1020 at center to #05070D at the edges), with a faint dot-grid texture (4% opacity) and a slow-drifting soft glow blob behind the main content.
- **Palette:**
  - Primary: Postgres blue #336791, brightened to #4F8CC9 for glows
  - Accent 1: electric cyan #22D3EE (connections, lines, highlights)
  - Accent 2: violet #A78BFA (the visibility and security story)
  - Accent 3: warm coral #FB7185 (rejections and errors, used sparingly)
  - Success: mint #34D399 (passing checks)
  - Text: #E6EAF2 for headings, #94A3B8 for body
- **Typography:** geometric sans for headings (Inter Tight, Satoshi or similar), 600–700 weight, tight tracking (-1%). Monospace (JetBrains Mono or Fira Code) for all SQL, table names and column names. Headings around 44–56 pt, body 16–20 pt, generous line height.
- **Shapes:** glassmorphism cards (8% white fill, 1px border at 12% white, 20px background blur, 16px radius, soft inner highlight on the top edge). Subtle colored shadow under each card that matches its accent.
- **Icons:** thin-line (1.5px) icons: user, users, file-text, message-circle, heart, bookmark, hash, mail, lock, eye, shield-check, database.
- **Global motion language:**
  - Easing: ease-out-expo for entrances, ease-in-out-cubic for movement, a small spring overshoot (about 1.05 scale) for "pop" moments.
  - Durations: 400–700 ms per element; stagger siblings by 60–90 ms.
  - Default entrance: fade + rise 16px + slight de-blur (8px to 0).
  - Ambient motion on every slide: the background glow drifts slowly (20 s loop), and the dot grid has a slight parallax.
  - Slide transitions: smooth morph or "magic move" between slides; shared elements (logo mark, slide number, accent line) glide to their new positions instead of cutting.
  - Every slide has a small footer: a database icon with "social-network-database", plus a slide counter "01 / 04" whose number rolls like an odometer on each transition.

---

## Slide 1: Title / hook

**Headline:** "The Social Graph, Built Right in Postgres"
**Subheadline:** "11 tables. 3 visibility levels. Every rule enforced by the database itself."
**Tag chips (row under the subheadline):** `PostgreSQL 16` · `Docker Compose` · `Pure SQL` · `Tested`

**Visual:** at the right or center-right, a glowing **network graph** of 5 avatar nodes labeled with the sample users **amina, rafi, lina, noah, priya**. Draw the directed follow edges from the sample data as curved cyan arrows:
- amina → rafi, amina → lina, rafi → amina, lina → priya, noah → rafi

**Animation sequence:**
1. Background glow fades in from black (600 ms) while the dot grid fades up.
2. Avatar nodes pop in one by one with a spring (stagger 90 ms), each with an expanding ring ripple.
3. Follow edges **draw themselves** along their paths (stroke-dashoffset style, 500 ms each, staggered). A tiny glowing particle then travels along each edge and keeps looping slowly.
4. Headline reveals word by word with a mask wipe from below; "Postgres" gets a blue-to-cyan gradient shimmer that sweeps across once.
5. Subheadline fades and rises. The numbers "11" and "3" count up from 0.
6. Tag chips slide in from the left with stagger, and each border glows briefly on arrival.
7. Idle: nodes bob gently (2–3px, different phases), and the amina ↔ rafi mutual-follow edge pulses softly to show it runs both ways.

---

## Slide 2: The data model (11 tables)

**Title:** "One Fact per Row: The Data Model"
**Kicker (small caps above the title):** `SCHEMA · social`

**Visual:** a clean, stylized **entity-relationship diagram** with `USERS` as a glowing hub in the center. Show 11 table cards in monospace, grouped by color:
- **Identity (blue):** `users`, `profiles`, `follows`
- **Content (cyan):** `posts`, `comments` (self-referencing loop arrow for threaded replies), `hashtags`, `post_hashtags`
- **Engagement (violet):** `post_reactions`, `comment_reactions`, `bookmarks`
- **Messaging (mint):** `direct_messages`

Each card shows the table name and 2–3 key columns with small PK/FK badges (for example, `users`: `id PK`, `username UK`, `email UK`; `comments`: `id PK`, `post_id FK`, `parent_comment_id FK`).

**Side callouts (3 small glass cards):**
- "Composite primary keys: one follow, one reaction, one bookmark per user"
- "Replies must stay on the same post, enforced by the composite FK `(post_id, parent_comment_id)`"
- "Engagement counts are computed from source rows, never stored"

**Animation sequence:**
1. The `users` hub scales in from 0.6 with a spring and emits a radial pulse.
2. Connector lines **grow outward** from the hub to each table position. Cards then flip or fade in at the line ends, one group at a time (Identity → Content → Engagement → Messaging), with an 80 ms stagger inside each group.
3. Inside each card, the column rows type in quickly, and the PK/FK badges pop in last.
4. The `comments` self-reference loop arrow draws itself as a circle, then a tiny "reply" bubble travels around it once.
5. A cyan "relationship" highlight runs along the path `users → posts → comments → comment_reactions`, lighting each card as it passes, to tell the story of one interaction.
6. Callout cards slide in from the right, each with a thin accent line that draws in from the left.
7. Idle: the connector lines show a slow flowing dash pattern, like data in motion.

---

## Slide 3: Privacy and integrity, enforced in the database

**Title:** "Who Sees What, and What Can Never Happen"

**Left half: visibility rules.** Three stacked cards with icons:
- 🌐 `public`: "Anyone, including anonymous readers"
- 👥 `followers`: "The author and their current followers"
- 🔒 `private`: "Only the author"

Below them, a code card with the core of the function:
```sql
CREATE FUNCTION social.visible_posts(viewer_id bigint)
RETURNS SETOF social.posts ...
WHERE visibility = 'public'
   OR author_id = viewer_id
   OR (visibility = 'followers' AND EXISTS (follow ...))
```

**Right half: "The database says no."** A grid of 6 small rejection chips, each with a coral ✕ icon:
- Self-follow
- Duplicate follow or reaction
- Replying across posts
- Comment cycles (parent ID must be smaller than the reply's ID)
- Messaging yourself
- `read_at` earlier than `sent_at`

Bottom strip: "Cascading deletes: removing an account cleanly removes its profile, posts, comment subtrees, reactions, bookmarks and messages."

**Animation sequence:**
1. The slide splits open from the center: a thin vertical violet line draws top to bottom, and both halves slide out from it.
2. Visibility cards enter one at a time. Each icon does a micro-animation: the globe spins once, the people icon gains a second figure, and the lock clicks shut with a small bounce.
3. **Interactive-feeling demo:** a "viewer" avatar (amina) slides across the three cards. The `public` card lights mint, `followers` lights mint (she follows the author), and on a second pass as "anonymous" the `followers` and `private` cards dim with a frosted blur and a lock overlay.
4. The SQL card types in line by line with syntax highlighting (keywords in violet, strings in mint, identifiers in cyan) and a blinking cursor. Each `OR` branch glows while its matching visibility card glows on the left.
5. Rejection chips drop in with stagger. Each one does a quick **horizontal shake** (the "denied" gesture) as its coral ✕ draws itself.
6. The cascade strip animates like dominoes: small icons (user → posts → comments → reactions → messages) tip over in sequence and fade.
7. Idle: a faint shield outline behind the right half breathes slowly (opacity 6% ↔ 12%).

---

## Slide 4: Run it, query it, trust it

**Title:** "Up in One Command. Verified on Every Run."

**Left: terminal card** (macOS-style window with traffic-light dots, monospace):
```sh
docker compose up -d --wait --build
psql ... < sql/03_examples.sql
psql ... < tests/verify.sql
```

**Center: "7 ready-made queries".** A vertical list with numbered pills:
1. Home feed
2. Hashtag discovery
3. Threaded comments (recursive CTE)
4. Engagement counts
5. Visible bookmarks
6. Direct-message history
7. Unread inbox

**Right: verification panel.** A tall glass card titled `tests/verify.sql` with grouped check rows and mint check marks:
- Visibility rules ✓
- Integrity constraints ✓
- Cascade deletes ✓
- "All test writes roll back, so the data stays clean"

**Stat row (bottom):** `11 tables` · `14 indexes` · `5 sample users` · `7 queries` · `1 command`

**Closing line:** "Schema-first. Constraint-driven. Production-minded."

**Animation sequence:**
1. The terminal window zooms up from 0.9 with a soft shadow bloom. The traffic-light dots pop in left to right.
2. Commands type out character by character with a blinking block cursor. After each command, a short mint "✓ done" line fades in, and a tiny spinner turns into a check mark before the next command starts.
3. The query list cascades in, and each number pill fills with a cyan gradient sweep. Item 3 ("recursive CTE") briefly expands a mini tree icon that branches out to show nesting.
4. Verification rows tick in one by one. Each check mark **draws its stroke**, then the row background flashes mint at 10% and fades. When all rows are done, the whole panel border glows mint once ("all tests passed").
5. Stat numbers count up from 0 with an odometer roll, staggered left to right.
6. The closing line reveals with a letter-spacing tightening effect (from wide tracking to normal) plus a fade, then a thin gradient underline (blue → cyan → violet) draws beneath it.
7. Final beat: the graph nodes from slide 1 drift back in faintly in the background at 15% opacity, which closes the loop on the story.

---

## Global quality notes

- Keep slides uncluttered: no more than about 40 words of body text per slide besides code and diagram labels. Let the visuals carry the story.
- Keep all SQL, table names and column names in monospace and exactly as written above.
- Use consistent alignment on a 12-column grid with generous margins (at least 64 px).
- Each animation should have a purpose: it reveals structure, shows a relationship, or confirms a rule. Avoid gratuitous spinning or bouncing.
- Respect hierarchy: the headline animates first, then the main visual, then supporting details.
- The total build time per slide should be 4–7 seconds, then settle into calm idle motion.
