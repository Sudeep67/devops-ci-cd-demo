# ─────────────────────────────────────────────
# Stage 1: Builder
# Installs dependencies in an isolated layer.
# This keeps the final image clean and minimal.
# ─────────────────────────────────────────────
FROM python:3.12-slim AS builder

WORKDIR /app

# Install dependencies first (layer caching — only re-runs if requirements change)
COPY requirements.txt .
RUN pip install --upgrade pip && \
    pip install --no-cache-dir --prefix=/install -r requirements.txt

# ─────────────────────────────────────────────
# Stage 2: Production Image
# Copies only the installed packages + app code.
# No build tools, no pip, no cache — stays lean.
# ─────────────────────────────────────────────
FROM python:3.12-slim AS production

WORKDIR /app

# Copy installed packages from builder stage
COPY --from=builder /install /usr/local

# Copy application source
COPY app.py .

# Non-root user for security
RUN addgroup --system appgroup && adduser --system --ingroup appgroup appuser
USER appuser

# Runtime config
ENV ENV=production
ENV APP_VERSION=1.0.0

EXPOSE 5000

# Use gunicorn for production serving
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--timeout", "60", "app:app"]
