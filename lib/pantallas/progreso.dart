import 'package:flutter/material.dart';

import '../datos/progreso.dart';
import '../formato.dart';
import '../tema.dart';
import '../widgets/comunes.dart';

/// Lista de ejercicios hechos, con el peso actual y cuánto cambió.
/// Tocar uno abre todas las veces que se hizo.
class ListaProgreso extends StatelessWidget {
  const ListaProgreso({super.key, required this.progresos});

  final List<ProgresoEjercicio> progresos;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in progresos)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _TarjetaProgreso(
              progreso: p,
              alTocar: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => PantallaProgresoEjercicio(progreso: p)),
              ),
            ),
          ),
      ],
    );
  }
}

class _TarjetaProgreso extends StatelessWidget {
  const _TarjetaProgreso({required this.progreso, required this.alTocar});

  final ProgresoEjercicio progreso;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final p = progreso;
    final ultimo = p.registros.first;
    final cambio = p.cambio;
    final veces = p.registros.length;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.nombre,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Última vez: ${resumenRegistro(ultimo)} · '
                      '${fechaConDia(ultimo.fecha).toLowerCase()}',
                      style: const TextStyle(fontSize: 14, color: Colores.gris),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (cambio != null && veces > 1) _EtiquetaCambio(cambio: cambio, desdeElInicio: true),
                        Etiqueta(
                          veces == 1 ? '1 vez' : '$veces veces',
                          fondo: Colores.fondo,
                          color: Colores.gris,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colores.gris),
            ],
          ),
        ),
      ),
    );
  }
}

class _EtiquetaCambio extends StatelessWidget {
  const _EtiquetaCambio({required this.cambio, this.desdeElInicio = false});

  final double cambio;
  final bool desdeElInicio;

  @override
  Widget build(BuildContext context) {
    final igual = cambio.abs() < 0.001;
    final texto = igual
        ? (desdeElInicio ? 'Mismo peso que al inicio' : 'Mismo peso')
        : '${textoCambioKg(cambio)}${desdeElInicio ? ' desde el inicio' : ''}';
    if (igual) {
      return Etiqueta(texto, fondo: Colores.fondo, color: Colores.gris);
    }
    return cambio > 0
        ? Etiqueta(texto)
        : Etiqueta(texto, fondo: Colores.ambarFondo, color: Colores.ambarTexto);
  }
}

/// Todas las veces que se hizo un ejercicio, con el peso de cada serie.
class PantallaProgresoEjercicio extends StatelessWidget {
  const PantallaProgresoEjercicio({super.key, required this.progreso});

  final ProgresoEjercicio progreso;

  @override
  Widget build(BuildContext context) {
    final p = progreso;
    final inicial = p.pesoInicial;
    final actual = p.pesoActual;
    final cambio = p.cambio;
    return Scaffold(
      appBar: AppBar(title: Text(p.nombre)),
      body: Ancho(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            if (actual != null) ...[
              Row(
                children: [
                  _Cifra('Al empezar', formatoKg(inicial)),
                  const SizedBox(width: 8),
                  _Cifra('Ahora', formatoKg(actual)),
                  const SizedBox(width: 8),
                  _Cifra('Cambio', cambio == null ? '—' : textoCambioKg(cambio)),
                ],
              ),
              const SizedBox(height: 18),
            ],
            const Text(
              'Cada vez que lo hiciste',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < p.registros.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _TarjetaRegistro(
                  registro: p.registros[i],
                  cambio: p.cambioRespectoAnterior(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colores.borde),
        ),
        child: Column(
          children: [
            Text(etiqueta, style: const TextStyle(fontSize: 13, color: Colores.gris)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valor,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRegistro extends StatelessWidget {
  const _TarjetaRegistro({required this.registro, required this.cambio});

  final RegistroEjercicio registro;
  final double? cambio;

  @override
  Widget build(BuildContext context) {
    final r = registro;
    const estiloEncabezado = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Colores.gris,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    fechaConDia(r.fecha),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                if (cambio != null) _EtiquetaCambio(cambio: cambio!),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              children: [
                SizedBox(width: 56, child: Text('Serie', style: estiloEncabezado)),
                Expanded(child: Text('Reps', style: estiloEncabezado)),
                Expanded(child: Text('Peso', style: estiloEncabezado)),
                SizedBox(width: 72, child: Text('Dolor', style: estiloEncabezado)),
              ],
            ),
            for (final s in r.series)
              Container(
                padding: const EdgeInsets.only(top: 6, bottom: 2),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFEEF0EC))),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${s.numeroSerie}',
                        style: const TextStyle(color: Colores.gris),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        s.repeticiones == null
                            ? '—'
                            : '${s.repeticiones}${s.enSegundos ? ' s' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        formatoKg(s.pesoKg),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: s.dolor == null
                            ? const Text('—')
                            : InsigniaDolor(dolor: s.dolor!, prefijo: ''),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
