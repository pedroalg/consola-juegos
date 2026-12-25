-- Lo genera cuerpos.py.  Por cuerpo (h hombre, m mujer): animación = {primera pose, cuántas, en bucle, m/s a los que avanza}
return {fps = 30, huesos = 23,
  h = {quieto = {0, 75, true, 0.000}, anda = {75, 40, true, 1.009}, trota = {115, 28, true, 5.544}, corre = {143, 20, true, 8.538}, habla = {163, 88, true, 0.000}, golpe = {251, 10, false, 0.000}, cae = {261, 72, false, 0.280}, coge = {333, 60, false, 0.000}, punio = {393, 26, false, 0.000}, sentado = {419, 50, true, 0.000}, baila = {469, 30, true, 0.000}, formal = {499, 40, true, 1.009}, agachado = {539, 88, true, 0.000}, apunta = {627, 50, true, 0.000}, manos = {677, 1, false, 0.000}},
  m = {quieto = {0, 75, true, 0.000}, anda = {75, 40, true, 0.991}, trota = {115, 28, true, 5.444}, corre = {143, 20, true, 8.383}, habla = {163, 88, true, 0.000}, golpe = {251, 10, false, 0.000}, cae = {261, 72, false, 0.275}, coge = {333, 60, false, 0.000}, punio = {393, 26, false, 0.000}, sentado = {419, 50, true, 0.000}, baila = {469, 30, true, 0.000}, formal = {499, 40, true, 0.991}, agachado = {539, 88, true, 0.000}, apunta = {627, 50, true, 0.000}, manos = {677, 1, false, 0.000}},
  tipo = {
    heroe = {cuerpo = 'h', e = 1.00},
    chico = {cuerpo = 'h', e = 0.97},
    senor = {cuerpo = 'h', e = 1.00},
    traje = {cuerpo = 'h', e = 1.01},
    camarero = {cuerpo = 'h', e = 1.00},
    turista = {cuerpo = 'h', e = 1.00},
    guardia = {cuerpo = 'h', e = 1.02},
    mujer = {cuerpo = 'm', e = 1.00},
    vestido = {cuerpo = 'm', e = 1.00},
    abuela = {cuerpo = 'm', e = 0.94},
    rizos = {cuerpo = 'm', e = 0.98},
    corredora = {cuerpo = 'm', e = 1.00},
  },
}
