# Ambiances de la recette « miniature.png », par zone : tout ce qui change d'une zone à l'autre, rien d'autre.
#   block : bloc scellé ; ground, strip : sol et bandes lumineuses ; rim : contre-jour (linéaire, 0 à 1)
#   corner, top, mid, low : ciel, du coin à l'horizon ; ray : traits de vitesse ; ring : contour du gardien
#   key : force des lumières sur le gardien (1 par défaut ; moins pour un gardien blanc) ; tip : pointes du bloc ; dim : teinte du corps
THEMES = {
    1: dict(block="Forest", ground=(74, 120, 52), strip=(190, 255, 70), rim=(.35, 1, .12), corner=(22, 140, 60), top=(60, 186, 84), mid=(128, 218, 96), low=(206, 244, 130), ray=(246, 255, 204), ring=(236, 255, 160)),
    2: dict(block="Desert", ground=(206, 150, 82), strip=(255, 226, 90), rim=(1, .5, .12), corner=(22, 128, 214), top=(64, 172, 236), mid=(150, 214, 240), low=(255, 232, 168), ray=(255, 253, 226), ring=(255, 246, 186)),
    3: dict(block="Volcano", ground=(112, 68, 64), strip=(255, 150, 10), rim=(1, .3, .05), corner=(255, 66, 6), top=(255, 146, 62), mid=(255, 174, 72), low=(255, 218, 110), ray=(255, 247, 190), ring=(255, 243, 150), tip=(168, 44, 60), dim=(.8, .64, .78)),
    8: dict(block="Ice", ground=(112, 176, 226), strip=(150, 250, 255), rim=(.1, .5, 1), corner=(18, 74, 214), top=(40, 130, 240), mid=(88, 186, 252), low=(140, 216, 255), ray=(240, 253, 255), ring=(232, 254, 255), key=.45),
    10: dict(block="Jungle", ground=(66, 104, 74), strip=(90, 255, 170), rim=(.1, 1, .55), corner=(4, 96, 100), top=(16, 146, 128), mid=(60, 194, 146), low=(176, 240, 160), ray=(236, 255, 220), ring=(224, 255, 180)),
}
