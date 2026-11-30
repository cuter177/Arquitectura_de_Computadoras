# Proyecto final en la DE10-Standard

Pone en la placa el mismo motor de microcódigo genérico con dos programas:
multiplicación **shift-add** y **división entera**, ambos ejecutados sobre el
datapath 3 descrito a nivel RTL. Todo se elige con `SW[9:8]`.

```
fpga/
  top_placa.vhd        envoltorio: FSM de captura, selección de programa
                       y mapeo de displays/LEDs
  tb_top_placa.vhd     comprueba los programas desde KEY/SW y verifica displays
  top_placa.qpf        proyecto Quartus (doble clic para abrir)
  top_placa.qsf        dispositivo, fuentes y pines
  top_placa.sdc        restricciones de tiempo (CLOCK_50 = 20 ns)
  output_files/        .sof generado (ignorado por git)
```

## Controles

| Elemento | Función |
|---|---|
| `SW[9:8]` | programa: `00` multiplicación, `01` división, `10` sin uso |
| `SW[7:0]` | operando A (1.ª pulsación) y B (2.ª pulsación) |
| `KEY0` | 1.ª pulsación captura A, 2.ª captura B y arranca |
| `KEY3` | reset general (pulsador activo a nivel bajo) |

## Qué se ve

| Salida | Significado |
|---|---|
| `HEX5:HEX4` | operando A (8 bits en hexadecimal) |
| `HEX3:HEX2` | operando B durante la captura; **residuo R** al terminar una división |
| `HEX1:HEX0` | resultado: producto (modo `00`) o cociente (modo `01`) |
| `LEDR[1:0]` | modo activo |
| `LEDR[3:2]` | estado: `00` listo, `01` esperando B, `10` ocupado, `11` fin |
| `LEDR[4]` | flag `cero` latcheado al terminar |
| `LEDR[8]` | préstamo de la última resta (útil en la división) |
| `LEDR[5]` | resultados válidos (estado FIN) |
| `LEDR[6]` | ocupado |
| `LEDR[7]` | esperando el segundo operando (shift-add) |

## Flujo de uso

```
  ┌────────────────┐   ┌────────────────┐   ┌────────────────┐
  │ 1. Elegir modo │──►│ 2. Poner SW    │──►│ 3. KEY0 y leer │
  │    con SW[9:8] │   │   [7:0] (dato) │   │   HEX / LEDR   │
  └────────────────┘   └────────────────┘   └────────────────┘
```

Los resultados que importan quedan **latcheados** en `FIN`: mover los switches
después no los cambia. Para repetir, pulsa `KEY0` otra vez (o `KEY3` para
empezar de cero).

## Guion de demostración

| Paso | Acción | Resultado esperado |
|---|---|---|
| 1 | `KEY3`, `SW = 00 00000100` (modo 00, A=4) | `LEDR[1:0]=00`, estado `00` |
| 2 | `KEY0` | estado `01` (esperando B); HEX5:4 muestra `04` |
| 3 | `SW = 00 00000011` (B=3), `KEY0` | estado `10` (ocupado) |
| 4 | Esperar a `LEDR[5]=1` | HEX1:0 = `0C` (12 = 4×3) |
| 5 | `KEY3`, `SW = 01 00001101` (modo 01, A=13), `KEY0` | estado `01`, HEX5:4 = `0D` |
| 6 | `SW = 01 00000101` (B=5), `KEY0` | estado `10` (ocupado) |
| 7 | Esperar a `LEDR[5]=1` | HEX1:0 = `02` (cociente), HEX3:2 = `03` (residuo) |

## Cómo leer las salidas

- Los displays son hexadecimales y están activos a nivel bajo (`hex7seg`).
  `0C` son dos dígitos: HEX1=`0`, HEX0=`C`.
- En ambos modos HEX5:4 = A y, durante la captura, HEX3:2 = B. Al terminar una
  división, HEX3:2 pasa a mostrar el residuo y HEX1:0 el cociente: se cumple
  `A = cociente × B + residuo` (13 = 2×5 + 3).
- La secuencia de fases es de **dos fases activas** (más par que una sola):
  adelante `0011 → 0110 → 1100 → 1001`, atrás la inversa.

## Lo que no se ve

El `paso` del microcódigo, `wr_acc`, `out_en` y el `cero` interno duran
microciclos de 50 MHz y no se aprecian a
simple vista. Para inspeccionarlos, ejecuta `scripts/vhdl-sim proyecto-final
tb_top_placa` y abre el VCD con `scripts/vhdl-wave`.

## Errores típicos

| Lo que haces | Por qué "no funciona" |
|---|---|
| Mover `SW` sin pulsar `KEY0` | las entradas se capturan solo en el flanco de `KEY0` |
| Pulsar `KEY0` una sola vez | faltaba capturar B: el diseño está en `LEDR[3:2]=01` |
| Mantener `KEY0` pulsado | un flanco = una acción; suelta y vuelve a pulsar |
| Displays en blanco o invertidos | son ánodo común: el segmento se enciende con `0` |

## Compilar y programar

1. **Abrir**: doble clic en `top_placa.qpf`.
2. **Compilar**: `Processing → Start Compilation` (`Ctrl+L`). Revisa
   `Flow Summary` y que no haya *Ignored assignments* sobre `step_out`,
   `dir_out`, `en_out` ni `ms_out`.
3. **Programar**: `Tools → Programmer` → `Hardware Setup…` (USB-Blaster II),
   `Add File…` → `output_files/top_placa.sof`, marcar **Program/Configure** y
   `Start`.

## Antes de ir al laboratorio

- [ ] Llevar `output_files/top_placa.sof` en un pendrive o correo.
- [ ] Llevar esta guía impresa o en el móvil.
- [ ] Llevar el repo (o al menos `fpga/` y `vhdl/fpga-de10/src/`).
- [ ] Cable micro-USB al conector **USB-Blaster II** (no al UART).
- [ ] Tras programar: `KEY3`, primera lectura y comprobar que responde.
