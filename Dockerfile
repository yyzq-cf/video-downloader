FROM python:3.12-slim

LABEL maintainer="ywsj"
LABEL description="ywsj Video Downloader - Web UI for yt-dlp with Cloudflare bypass and auth"

# Version injected by CI (build-arg)
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    curl \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Install Deno (yt-dlp YouTube 提取需要 JS 运行时, 否则部分格式缺失)
# 见 https://github.com/yt-dlp/yt-dlp/wiki/EJS
RUN curl -fsSL https://deno.land/install.sh | DENO_INSTALL=/usr/local sh -s -- \
    && deno --version

# Install Python dependencies (yt-dlp 不锁版本, 每次构建取最新)
# CI 传入变化的 YTDLP_CACHEBUST 打破层缓存, 否则 --cache-from 会复用旧 pip 层导致永远拿不到新版本
ARG YTDLP_CACHEBUST=local
RUN pip install --no-cache-dir --upgrade flask gunicorn yt-dlp curl_cffi  # 浮动版本, 每次 CI 重建都拉最新

# App directory
WORKDIR /app

COPY . .

# Download + data directories
RUN mkdir -p /app/downloads /app/data

VOLUME /app/downloads
VOLUME /app/data

EXPOSE 5200

# Default auth (override with env vars)
ENV AUTH_USERNAME=admin
ENV AUTH_PASSWORD=admin123

# Single worker + multiple threads: tasks dict lives in-process memory,
# must be shared across all requests (download threads + polling)
CMD ["gunicorn", "--bind", "0.0.0.0:5200", "--workers", "1", "--threads", "8", "--timeout", "600", "app:app"]
