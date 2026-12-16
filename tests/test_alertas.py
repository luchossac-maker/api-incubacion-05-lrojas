from app.alertas import fuera_de_rango


def test_temperatura_normal():
    assert fuera_de_rango(37.5) is False


def test_temperatura_alta():
    assert fuera_de_rango(38.4) is True


def test_temperatura_baja():
    assert fuera_de_rango(36.0) is True
