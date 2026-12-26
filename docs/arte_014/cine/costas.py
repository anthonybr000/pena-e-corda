"""tirinhas de quem anda de costas: 3 passos de Arch, lobo e Bram"""
from gente import *
novo(1500, 460, 26)
mundo('a9b6cf', .55)
sol((48, 12, 25), 2.4, 'fff4e6'); sol((62, 0, 170), 2.6, 'dfeaff', 20)
fn = {'arch': lambda p: arch(p, joga=.10 + .05 * p), 'lobo': lambda p: lobo(p, rabo=p), 'bram': lambda p: bram(p, joga=.12 + .05 * p)}
for q in fn:
    camada(q)
    for i, p in enumerate((-1, 0, 1)):
        with grupo((-2.3 + 2.3 * i, 0, 0), (0, 0, rad(180 - 14))): fn[q](p)
camera((0, -9, 3.4), (0, 0, .98), orto=2.116)
rende('costas', ['arch', 'lobo', 'bram'], so=True)
