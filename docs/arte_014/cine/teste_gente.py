from gente import *
novo(1400, 520, 24)
mundo('8fa6c8', .7)
sol((50, 10, 30), 3.2, 'fff0dd'); sol((60, 0, -150), 1.6, '9fc0ff')
terreno(lambda x, y: 0, -9, 9, -5, 9, mat('ch', '8c8f9a', .8, 0), 4, 4)
def em(x, f, *a, rz=180-25, **k):
    with grupo((x, 0, 0), (0, 0, rad(rz))): f(*a, **k)
em(-3.6, arch, 1.0); em(-2.4, arch, pose='joelho', rz=180); em(-1.1, bram, -1.0); em(.3, lobo, 1.0); em(1.5, lobo, pose='senta', rz=160); em(2.8, lobo, pose='deita', rz=200); em(3.9, arch, 0, rz=30); 
camera((0, -9, 2.4), (0, 0, .75), 50)
bpy.context.scene.camera.data.sensor_fit='HORIZONTAL'
rende('gente', ['tudo'])
