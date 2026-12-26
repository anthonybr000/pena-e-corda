from comp import *
import sys
sheet([compose(n,0.95,r,bg=(70,92,120,255)) for n in ['espectro','eco_sombra','vigia_espectro','eco_teodor','eco_cardo','eco_grumo','corvo_espectro','urso_espectro'] for r in ['','brava']],8).save('m1.png')
