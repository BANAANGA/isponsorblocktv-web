FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    ISPBTV_DATA_DIR=/data

# Pull in OS security patches (zlib1g) and current pip/setuptools
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/* && \
    pip install --no-cache-dir --upgrade "pip>=26.3.1" "setuptools>=84.2.1"

WORKDIR /app
COPY pyproject.toml README.md ./
COPY webui ./webui
# pip and setuptools are removed at the end of this step: pip bundles an old
# setuptools (70.3.0) that scanners flag, and the runtime doesn't need either.
# iSponsorBlockTV 2.11.0 hard-pins aiohttp==3.14.3 (vulnerable), so upgrade it after install
# (aiohttp 3.14.5 also pulls yarl>=1.25.1 past the 1.24.5 pin; the app runs fine with it)
RUN pip install --no-cache-dir . && \
    pip install --no-cache-dir "aiohttp>=3.14.5" && \
    useradd --system --uid 10001 --create-home webapp && \
    mkdir -p /data && chown webapp:webapp /data && \
    pip uninstall -y pip setuptools

USER webapp
VOLUME ["/data"]
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/api/auth/status', timeout=2)"
CMD ["python", "-m", "uvicorn", "webui.app:app", "--host", "0.0.0.0", "--port", "8000"]
