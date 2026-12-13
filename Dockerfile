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

# Install Python dependencies (shell 形式单行, 尾部注释不会破坏续行)
RUN pip install --no-cache-dir flask gunicorn yt-dlp==2026.12.12 curl_cffi  # yt-dlp 固定版本, 便于追溯引擎升级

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
