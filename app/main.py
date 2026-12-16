from fastapi import FastAPI

from app.alertas import fuera_de_rango
from app.lecturas import router as lecturas_router

app = FastAPI(title="API de incubacion")
app.include_router(lecturas_router)


@app.get("/incubadoras/{incubadora_id}/estado")
def estado(incubadora_id: int, temp: float):
    return {"incubadora": incubadora_id, "temp": temp, "alerta": fuera_de_rango(temp)}
