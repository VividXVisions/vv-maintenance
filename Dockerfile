FROM nginx:alpine

# Remove the default nginx welcome page + swap in our single static file.
# Every request (regardless of path) returns index.html — the Traefik errors
# middleware forwards the original client request to "/", so the server only
# needs to handle the one path.
RUN rm -rf /usr/share/nginx/html/*
COPY index.html /usr/share/nginx/html/index.html

# Custom config: serve index.html for ALL paths (including /api/* etc. that
# clients might have deep-linked to) with a 503 status so downstream caches
# and monitoring tools recognize this as "service unavailable", not a real
# 200 OK.
RUN printf '%s\n' \
    'server {' \
    '    listen 80 default_server;' \
    '    listen [::]:80 default_server;' \
    '    server_name _;' \
    '    root /usr/share/nginx/html;' \
    '    index index.html;' \
    '    # Disable logs to keep the Coolify log stream clean. If needed, point' \
    '    # access_log at /dev/stdout instead.' \
    '    access_log off;' \
    '    location / {' \
    '        # Return 503 with the maintenance HTML body. Cloudflare + the' \
    '        # Traefik errors middleware preserve the body on non-2xx.' \
    '        add_header Cache-Control "no-store, no-cache, must-revalidate" always;' \
    '        add_header Retry-After "60" always;' \
    '        try_files /index.html =503;' \
    '        error_page 404 =503 /index.html;' \
    '    }' \
    '    # Health endpoint Coolify hits to mark this container healthy.' \
    '    location = /health {' \
    '        access_log off;' \
    '        add_header Content-Type "text/plain" always;' \
    '        return 200 "ok";' \
    '    }' \
    '}' > /etc/nginx/conf.d/default.conf

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --spider -q http://127.0.0.1/health || exit 1
