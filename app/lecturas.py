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
