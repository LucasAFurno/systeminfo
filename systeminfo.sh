#!/usr/bin/env bash
set -euo pipefail

# Forzar locale predecible para parseos
export LC_ALL=C

# ====== Estilos (solo si hay TTY) ======
espaciado="============================================================"
if [ -t 1 ] && command -v tput >/dev/null 2>&1; then
  bold=$(tput bold); reset=$(tput sgr0)
  c1=$(tput setaf 6)   # cian
  c2=$(tput setaf 3)   # amarillo
else
  bold=""; reset=""; c1=""; c2=""
fi

titulo(){ printf "\n%s%s%s\n%s\n" "$bold" "${c1}$1" "$reset" "$espaciado"; }
cmd(){ command -v "$1" >/dev/null 2>&1; }

# ====== Encabezado ======
printf "Información del sistema\n%s\n" "$espaciado"

# SO y Kernel
titulo "SO y Kernel"
if [ -f /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  printf "SO:        %s\n" "${PRETTY_NAME:-Desconocido}"
else
  printf "SO:        (desconocido)\n"
fi
printf "Kernel:    %s\n" "$(uname -r)"
printf "Hostname:  %s\n" "$(hostname)"

# Uptime y carga
titulo "Uptime y Carga"
printf "Uptime:    %s\n" "$(uptime -p 2>/dev/null || true)"
printf "Load avg:  %s\n" "$(cut -d ' ' -f1-3 /proc/loadavg 2>/dev/null || true)"

# CPU
titulo "CPU"
if cmd lscpu; then
  printf "Modelo:    %s\n" "$(lscpu | awk -F: '/Model name/ {sub(/^ /,"",$2); print $2; exit}')"
else
  printf "Modelo:    %s\n" "$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^ //')"
fi
if cmd nproc; then
  cores="$(nproc)"
else
  cores="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo "?")"
fi
printf "Cores:     %s\n" "$cores"

# Memoria RAM
titulo "Estado de la memoria RAM"
if cmd free; then
  free -h
else
  awk '/MemTotal|MemFree|MemAvailable|SwapTotal|SwapFree/ {printf "%-14s %s\n",$1,$2}' /proc/meminfo 2>/dev/null || true
fi

# Disco
titulo "Disco (uso por sistema de archivos)"
df -hT -x tmpfs -x devtmpfs 2>/dev/null || df -h -x tmpfs -x devtmpfs

# Red
titulo "Red"
printf "IPs (LAN): %s\n" "$(hostname -I 2>/dev/null || true)"
if cmd ip; then
  ip route get 1.1.1.1 2>/dev/null | awk '/src/ {for(i=1;i<=NF;i++) if($i=="src"){print "Salida:   "$(i+1); exit}}'
fi

# GPU (si existe)
titulo "Gráficos"
if cmd lspci; then
  lspci | grep -Ei 'vga|3d|display' || printf "No detectado\n"
else
  printf "lspci no disponible\n"
fi

# Top procesos por RAM
titulo "Top 5 procesos por RAM"
# pid, %mem, %cpu, y comando completo (trunca a ancho de terminal, pero mejor que $11)
ps -eo user:12,pid,%mem,%cpu,cmd --sort=-%mem | head -n 6

printf "\n%s\n" "$espaciado"
printf "%sFin del reporte.%s\n" "$c2" "$reset"
