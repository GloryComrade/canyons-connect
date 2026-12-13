# Photo Drop and The Utah View

Both are Ryan's own apps with their own backends. Canyons Connect reads them
directly instead of keeping separate copies of the data.

| | The Utah View | Photo Drop |
|---|---|---|
| Repo | `GloryComrade/the-utah-view` (public) | `GloryComrade/photo_drop_app` (Flutter) + `photo_drop_cloudflare` (backend) |
| What | Monthly global-politics publication, theutahview.com | Google-Drive-style shared photo/video folders |
| Backend | Cloudflare Worker `utv-api` + D1 at `https://api.theutahview.com` | Cloudflare Pages Functions + D1 + R2 at `https://photo-drop.pages.dev/api` |
| Used here | `GET /api/stories`, `GET /api/stories/:id`, `POST /api/subscribe` | `GET /api/albums/:id`, `GET /api/photos?album=`, `GET /api/photos/:id/file?width=` |
| Sign-in needed | No | No for link-shared folders; uploads happen in Photo Drop |

Code: `lib/data/external/utah_view_client.dart`, `lib/data/external/photo_drop_client.dart`,
wired in `lib/data/providers.dart` (`newsProvider`, `photoEventsProvider`, `photosProvider`).

## The Utah View

On by default. Stories, region filters and the full article text come from the
live API. "Open in The Utah View" opens `https://theutahview.com/article.html?id=…`,
which lands in The Utah View app when it's installed (universal / app links)
and on the website otherwise. The Newsletters tab gets a card that subscribes
the signed-in email to the monthly newsletter.

- `--dart-define=UTAH_VIEW_LIVE=false` goes back to Firestore `news_items`.
- In mock mode, if the API can't be reached, the sample stories are shown.

## Photo Drop

1. In Photo Drop, make a folder (for example "Canyons Connect") and set its
   sharing to **Anyone with the link can upload**. Sub-folders inherit it.
2. Make one sub-folder per event (Homecoming, Winter Concert, ...).
3. Copy the folder's id from its link (`https://photo-drop.pages.dev/album/<id>`).
4. Build Canyons Connect with `--dart-define=PHOTO_DROP_ROOT_ALBUM=<id>`.

Each sub-folder shows as a drop: newest photo as the cover, photo and
contributor counts, and LIVE if something was uploaded in the last 3 days.
"Add in Photo Drop" opens that folder in Photo Drop, where students sign in
with Google and upload; pull to refresh shows the new photos.

Without `PHOTO_DROP_ROOT_ALBUM`, the in-app Firebase Storage drops from PR #2
are used as before.

### Why uploads hand off instead of happening in-app

Photo Drop's API accepts a Google ID token whose audience is Photo Drop's own
OAuth client (`120740386767-…`). Canyons Connect signs in through Firebase, so
its tokens have a different audience. Uploading in-app needs either a second
Google sign-in against Photo Drop's client (OAuth clients for each platform in
Photo Drop's Google Cloud project) or a backend change that accepts Canyons
Connect's Firebase tokens. Both are possible follow-ups.
