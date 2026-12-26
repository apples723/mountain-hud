FROM python:3.11-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .

ENV PYTHONDONTWRITEBYTECODE=1 TOKEN_FILE=/data/tokens.json
USER 10001:10001
EXPOSE 8787
CMD ["gunicorn", "--workers", "1", "--threads", "2", "--bind", "0.0.0.0:8787", "app:create_app()"]
