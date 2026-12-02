#!/usr/bin/env python3
##############################################################################
# OpenKH Linux Native Port - check-screenshot.py
# -----------------------------------------------------
# Valida que um screenshot não é uma imagem uniforme/preta.
# Reprova se o desvio padrão dos pixels for < 3 (imagem de uma só cor).
#
# Uso: python3 scripts/check-screenshot.py <imagem.png>
##############################################################################

import sys
from PIL import Image
import numpy as np

if len(sys.argv) < 2:
    print("Uso: python3 check-screenshot.py <imagem.png>")
    sys.exit(1)

image_path = sys.argv[1]

try:
    img = Image.open(image_path).convert("RGB")
    arr = np.array(img)
    std = arr.std()
    mean = arr.mean()

    if std < 3.0:
        print(f"REPROVADO: imagem uniforme/preta (std={std:.2f}, mean={mean:.2f})")
        sys.exit(1)
    else:
        print(f"APROVADO: imagem válida (std={std:.2f}, mean={mean:.2f}, tamanho={img.size})")
        sys.exit(0)
except Exception as e:
    print(f"ERRO: não foi possível analisar a imagem: {e}")
    sys.exit(1)
