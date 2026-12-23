extends RefCounted
## Queda de match-3 com UMA gravidade para todas as peças (posição analítica; nada de tween com
## duração própria por linha). Para cada peça que cai h células, no tempo u desde a largada dela:
##   y = destino - h + Queda.caiu(u, h) + d.dy ;  scale = d.esc   (d = Queda.deforma(u, h))

const G := 78.0              # células/s²
const VMAX := 21.0           # células/s (velocidade terminal)


## tempo para cair h células
static func tempo(h: float) -> float:
	var hv := VMAX * VMAX / (2.0 * G)
	return sqrt(2.0 * h / G) if h <= hv else VMAX / G + (h - hv) / VMAX


## quanto já caiu (células) depois de u s
static func caiu(u: float, h: float) -> float:
	if u <= 0.0:
		return 0.0
	var tv := VMAX / G
	var d := 0.5 * G * u * u if u < tv else VMAX * VMAX / (2.0 * G) + (u - tv) * VMAX
	return minf(d, h)


## atraso de largada: de baixo para cima na coluna (16 ms), do centro do estouro para fora (10 ms/coluna)
static func atraso(indice_na_coluna: int, dist_coluna: float) -> float:
	return minf(0.016 * indice_na_coluna, 0.096) + minf(0.010 * dist_coluna, 0.045)


## Estica conforme a velocidade no ar; no pouso amassa conforme a pancada e volta por mola
## amortecida (passa do ponto uma vez). dy (células) mantém o pé da peça no chão.
static func deforma(u: float, h: float) -> Dictionary:
	var tp := tempo(h)
	if u < tp:
		var vk := clampf(G * maxf(u, 0.0), 0.0, VMAX) / VMAX
		return {"esc": Vector2(1.0 - 0.09 * vk * vk, 1.0 + 0.12 * vk * vk), "dy": 0.0}
	var t := u - tp
	var forca := minf(VMAX, sqrt(2.0 * G * h)) / VMAX           # 1 linha = 0,59 ; 3 linhas = 1
	var s := 0.36 * forca * forca * exp(-t * 15.0) * sin(TAU * 4.8 * t + 0.2)
	return {"esc": Vector2(1.0 + s * 0.7, 1.0 - s), "dy": s * 0.5}


static func acabou(u: float, h: float) -> bool:
	return u > tempo(h) + 0.22
