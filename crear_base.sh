#!/usr/bin/env bash
# Crea los archivos base del Lab 5. No pisa archivos que ya existan.
set -e
mkdir -p app tests

crear() {
  if [ -e "$1" ]; then echo "ya existe: $1"; cat > /dev/null
  else cat > "$1"; echo "creado: $1"; fi
}

crear app/__init__.py <<'EOF'
EOF

crear app/alertas.py <<'EOF'
TEMP_MIN = 37.2
TEMP_MAX = 37.9


def fuera_de_rango(temp: float) -> bool:
    return temp < TEMP_MIN or temp > TEMP_MAX
EOF

crear app/lecturas.py <<'EOF'
import os

import psycopg
from fastapi import APIRouter

from app.alertas import fuera_de_rango

router = APIRouter()


def conectar():
    conn = psycopg.connect(os.environ["DATABASE_URL"], autocommit=True)
    conn.execute(
        "CREATE TABLE IF NOT EXISTS lecturas "
        "(id serial PRIMARY KEY, incubadora int, temp numeric(4,1), alerta boolean)"
    )
    return conn


@router.post("/incubadoras/{incubadora_id}/lecturas")
def guardar(incubadora_id: int, temp: float):
    alerta = fuera_de_rango(temp)
    with conectar() as conn:
        conn.execute(
            "INSERT INTO lecturas (incubadora, temp, alerta) VALUES (%s, %s, %s)",
            (incubadora_id, temp, alerta),
        )
    return {"guardada": True, "alerta": alerta}


@router.get("/lecturas")
def listar():
    with conectar() as conn:
        filas = conn.execute(
            "SELECT incubadora, temp, alerta FROM lecturas ORDER BY id DESC LIMIT 10"
        ).fetchall()
    return [{"incubadora": i, "temp": float(t), "alerta": a} for i, t, a in filas]
EOF

crear app/main.py <<'EOF'
from fastapi import FastAPI

from app.alertas import fuera_de_rango
from app.lecturas import router as lecturas_router

app = FastAPI(title="API de incubacion")
app.include_router(lecturas_router)


@app.get("/incubadoras/{incubadora_id}/estado")
def estado(incubadora_id: int, temp: float):
    return {"incubadora": incubadora_id, "temp": temp, "alerta": fuera_de_rango(temp)}
EOF

crear tests/test_alertas.py <<'EOF'
from app.alertas import fuera_de_rango


def test_temperatura_normal():
    assert fuera_de_rango(37.5) is False


def test_temperatura_alta():
    assert fuera_de_rango(38.4) is True


def test_temperatura_baja():
    assert fuera_de_rango(36.0) is True
EOF

crear pytest.ini <<'EOF'
[pytest]
pythonpath = .
testpaths = tests
EOF

crear requirements.txt <<'EOF'
fastapi==0.115.6
uvicorn==0.34.0
psycopg[binary]==3.2.3
pytest==8.3.4
EOF

crear Dockerfile <<'EOF'
FROM python:3.12-slim
WORKDIR /code
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
EOF

crear compose.yaml <<'EOF'
services:
  api:
    build: .
    ports:
      - "8000:8000"
    environment:
      DATABASE_URL: postgresql://incubadora:${POSTGRES_PASSWORD}@db:5432/incubadora
    depends_on:
      db:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:8000/docs')"]
      interval: 5s
      timeout: 3s
      retries: 10

  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_USER: incubadora
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: incubadora
    volumes:
      - datos:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U incubadora -d incubadora"]
      interval: 5s
      timeout: 3s
      retries: 10

volumes:
  datos:
EOF

crear .env.ejemplo <<'EOF'
POSTGRES_PASSWORD=clave-de-ejemplo
EOF

[ -e .env ] || cp .env.ejemplo .env

touch .gitignore
for linea in .env __pycache__/ .pytest_cache/; do
  grep -qxF "$linea" .gitignore || printf '\n%s\n' "$linea" >> .gitignore
done
echo "Listo."
