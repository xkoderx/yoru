#!/bin/sh
# fix-bling.sh — arreglo de un solo comando para un clon limpio de yoru.
# El submódulo bling trae un bug con awesome-git / Lua 5.5: en
# modules/bling/layout/init.lua asigna sobre la variable del bucle `for`
# (`p = p:gsub(...)`) y Awesome muere con:
#   attempt to assign to const variable 'p'
# Este script aplica el mismo arreglo que ya funciona en la PC de Patron
# (usar una variable local nueva en vez de reasignar `p`), sin tocar
# los submódulos ni editar nada a mano. Se puede correr las veces que
# se quiera: si ya está aplicado, no hace nada.
# Uso, desde la raíz del repo clonado:
#   git clone --recurse-submodules https://github.com/xkoderx/yoru.git
#   cd yoru && ./fix-bling.sh
set -eu
cd "$(dirname "$0")"
FILE="config/awesome/modules/bling/layout/init.lua"
if [ ! -f "$FILE" ]; then
  echo "No encontré $FILE"
  echo "Primero clona con submódulos: git clone --recurse-submodules https://github.com/xkoderx/yoru.git"
  echo "O dentro del repo: git submodule update --init --recursive"
  exit 1
fi
if grep -q 'local path = p:gsub' "$FILE"; then
  echo "El arreglo de bling ya está aplicado en $FILE, no hay nada que hacer."
  exit 0
fi
if ! grep -q 'p = p:gsub' "$FILE"; then
  echo "No encontré el patrón con el bug en $FILE (quizá bling ya lo corrigió)."
  exit 1
fi
python3 - "$FILE" <<'PY'
import sys
path = sys.argv[1]
text = open(path).read()
old = '        p = p:gsub("?.*", "")\n        local absolute_icon_path = p .. relative_icon_path\n'
new = ('        -- awesome-git / Lua 5.5 rechaza asignar a la variable del\n'
       '        -- bucle `for` (la trata como constante). Se usa una\n'
       '        -- variable local nueva en su lugar.\n'
       '        local path = p:gsub("?.*", "")\n'
       '        local absolute_icon_path = path .. relative_icon_path\n')
assert old in text, "patrón del bug no encontrado"
open(path, "w").write(text.replace(old, new, 1))
PY
if grep -q 'local path = p:gsub' "$FILE" && ! grep -q 'p = p:gsub' "$FILE"; then
  echo "Arreglo de bling aplicado en $FILE."
else
  echo "Algo salió mal verificando $FILE, revísalo a mano."
  exit 1
fi
