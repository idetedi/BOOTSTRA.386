#!/usr/bin/env bash
# Fusión a tres bandas: aplica al Sass de BOOTSTRA.386 los cambios que
# Bootstrap hizo entre la versión BASE y la NUEVA.
# Uso: scripts/merge-bootstrap.sh <scss-base> <scss-nueva> <scss-386>
set -euo pipefail

base=${1:?falta scss-base}
nueva=${2:?falta scss-nueva}
ours=${3:?falta scss-386}
conflictos=0

while IFS= read -r -d '' f; do
  rel=${f#"$nueva"/}
  if [[ ! -f "$base/$rel" ]]; then
    if [[ -f "$ours/$rel" ]]; then
      echo "AVISO  nuevo en Bootstrap pero ya existe en 386: $rel"
    else
      mkdir -p "$(dirname "$ours/$rel")"
      cp "$f" "$ours/$rel"
      echo "NUEVO  $rel"
    fi
    continue
  fi
  cmp -s "$base/$rel" "$f" && continue   # Bootstrap no lo cambió
  if [[ ! -f "$ours/$rel" ]]; then
    echo "AVISO  falta en 386: $rel"
    continue
  fi
  if git merge-file -L bergchy -L bootstrap-base -L bootstrap-nueva \
       "$ours/$rel" "$base/$rel" "$f"; then
    echo "OK     $rel"
  else
    n=$?
    conflictos=$((conflictos + n))
    echo "CONFL  $rel ($n)"
  fi
done < <(find "$nueva" -type f -name '*.scss' -print0 | sort -z)

# Ficheros que Bootstrap eliminó (no se borran solos: solo se avisa)
while IFS= read -r -d '' f; do
  rel=${f#"$base"/}
  [[ -f "$nueva/$rel" ]] || echo "AVISO  Bootstrap eliminó: $rel"
done < <(find "$base" -type f -name '*.scss' -print0 | sort -z)

echo "Conflictos totales: $conflictos"
