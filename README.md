# vv-maintenance

Always-on fallback container served by Traefik's `errors` middleware whenever
a client's Coolify app returns 502/503/504. Keeps any offline client site
from looking broken — visitors see a branded "back shortly" page instead
of a raw browser error.

## How it fits

```
visitor → Cloudflare → Traefik ─ 2xx/3xx/4xx ─► client container
                               └ 502/503/504 ─► vv-maintenance (this)
```

One Coolify app. Every client's router labels reference the middleware by
name (`maintenance-fallback`), which the Coolify app defined here exports.

## Deploy

Deploys as its own Coolify app pointing to this repo with
`base_directory=/maintenance-service`. The Traefik labels on the Coolify
app row (not this Dockerfile) declare the shared middleware:

```
traefik.http.services.vv-maintenance.loadbalancer.server.port=80
traefik.http.middlewares.maintenance-fallback.errors.status=502-504
traefik.http.middlewares.maintenance-fallback.errors.service=vv-maintenance
traefik.http.middlewares.maintenance-fallback.errors.query=/
```

These live as `custom_labels` on the Coolify app, managed by the CRM's
admin route `/api/admin/coolify/apply-maintenance`.

## Why it's self-contained

- nginx:alpine with one static file inlined — no JS, no fonts, no CDNs.
- Zero dependencies on the portal, CRM DB, or any client site.
- If every other service goes down, this still responds. That's the point.
- Returns HTTP **503** (not 200) so downstream caches and uptime monitors
  recognize "service unavailable" vs. a healthy 200 page.

## Editing the page

Change `index.html` and push to main. Coolify rebuilds and redeploys this
app automatically (same GitHub Actions workflow that covers every other
Coolify-backed site in this org).
