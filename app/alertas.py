TEMP_MIN = 37.2
TEMP_MAX = 37.9


def fuera_de_rango(temp: float) -> bool:
    return temp < TEMP_MIN or temp > TEMP_MAX
