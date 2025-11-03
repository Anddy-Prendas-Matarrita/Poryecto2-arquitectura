entrada = "nMap.txt"
salida = "nMap_limpio.txt"

validos = set("0123456789ABCDEF$&")

with open(entrada, "r") as f:
    data = f.read()

limpio = ''.join(ch for ch in data if ch in validos)

with open(salida, "w") as f:
    f.write(limpio)

print("✅ Mapa limpio guardado como", salida)
