FROM python:3.12-slim

WORKDIR /app

RUN pip install --no-cache-dir flask redis

RUN useradd --create-home appuser

COPY app.py .
COPY templates/ ./templates/

USER appuser

EXPOSE 5002

CMD ["python", "app.py"]