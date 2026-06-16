FROM oven/bun:1.3.14-slim AS builder

ENV PUPPETEER_SKIP_DOWNLOAD=true \
    PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true

WORKDIR /app

COPY package.json bun.lock ./
RUN bun install --frozen-lockfile --production

FROM oven/bun:1.3.14-slim AS runtime

RUN DEBIAN_FRONTEND=noninteractive apt-get update \
 && apt-get install -y --no-install-recommends chromium-headless-shell ca-certificates \
 && rm -f /usr/lib/chromium/libVkLayer_khronos_validation.so* /usr/lib/chromium/libVkICD_mock_icd.so* \
 && rm -rf /var/lib/apt/lists/* /var/cache/apt/* /usr/share/doc/* /usr/share/man/* /usr/share/info/*

ENV CHROME_PATH=/usr/bin/chromium-headless-shell \
    NODE_ENV=production \
    PUPPETEER_SKIP_DOWNLOAD=true \
    PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true

WORKDIR /app

COPY --from=builder --chown=bun:bun /app/node_modules ./node_modules
COPY --chown=bun:bun package.json bun.lock index.ts deepseek.ts kimi.ts gateway.ts ./
COPY --chown=bun:bun src ./src

# HF Space has writable /tmp only. Redirect session/logs/uploads to /tmp.
ENV KIMI_SESSION_DIR=/tmp/session/kimi \
    DEEPSEEK_SESSION_DIR=/tmp/session/deepseek \
    QWEN_SESSION_DIR=/tmp/session/qwen \
    KIMI_SESSION_MAP_FILE=/tmp/session/kimi/sessions.json \
    KIMI_DEVICE_FILE=/tmp/session/kimi/device.json \
    KIMI_BROWSER_PROFILE=/tmp/session/kimi/browser-profile \
    UPLOADS_DIR=/tmp/uploads \
    LOG_DIR=/tmp/logs \
    HOME=/tmp \
    PORT=7860 \
    KIMI_PORT=7860 \
    NON_INTERACTIVE=1 \
    SKIP_ACCOUNT_MENU=1

RUN install -d -o bun -g bun /tmp/session/kimi /tmp/session/deepseek /tmp/session/qwen /tmp/logs /tmp/uploads \
 && install -d -o bun -g bun /app/logs /app/uploads /app/session

USER bun

EXPOSE 7860

CMD ["bun", "run", "kimi.ts"]
