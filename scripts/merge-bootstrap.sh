#!/usr/bin/env bash
# Fusión a tres bandas: aplica al Sass de BOOTSTRA.386 los cambios que
# Bootstrap hizo entre la versión BASE y la NUEVA.
# Uso: scripts/merge-bootstrap.sh <scss-base> <scss-nueva> <scss-386>
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Uso: scripts/merge-bootstrap.sh <scss-base> <scss-nueva> <scss-386>" >&2
  echo "  <scss-base>  Sass de Bootstrap del que deriva ahora el de 386 (el scss-ref anterior)" >&2
  echo "  <scss-nueva> Sass de la versión nueva de Bootstrap" >&2
  echo "  <scss-386>   Sass de BOOTSTRA.386 que se actualiza" >&2
  exit 1
fi

base=$1
nueva=$2
ours=$3

# Seguridad: solo se fusiona sobre un scss-386 sin cambios pendientes, para que
# cualquier resultado se pueda deshacer con `git restore`.
if [[ -n "$(git status --porcelain -- "$ours")" ]]; then
  echo "ERROR  $ours tiene cambios sin commit: haz commit o restáuralos antes de fusionar." >&2
  exit 1
fi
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
