import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';
import 'sesion.dart';

/// Detalle de un día de la rutina, antes de empezar la sesión.
class DiaDetalle extends StatelessWidget {
  const DiaDetalle({
    super.key,
    required this.paciente,
    required this.dia,
    this.cuidados,
  });

  final Paciente paciente;
  final DiaRutina dia;
  final String? cuidados;

  Future<void> _empezar(BuildContext context) async {
    final guardada = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RegistrarSesion(paciente: paciente, dia: dia),
      ),
    );
    if (guardada == true && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final textoCuidados = cuidados?.trim() ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(dia.nombre)),
      bottomNavigationBar: BarraInferior(
        child: FilledButton.icon(
          onPressed: dia.ejercicios.isEmpty ? null : () => _empezar(context),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Empezar sesión'),
        ),
      ),
      body: Ancho(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text(
              '${dia.ejercicios.length} ejercicios',
              style: const TextStyle(color: Colores.gris),
            ),
            const SizedBox(height: 12),
            if (textoCuidados.isNotEmpty) ...[
              Aviso.cuidado('Cuidado: $textoCuidados'),
              const SizedBox(height: 12),
            ],
            if (dia.ejercicios.isEmpty)
              const MensajeVacio(
                icono: Icons.hourglass_empty,
                texto: 'Este día todavía no tiene ejercicios.',
              ),
            for (var i = 0; i < dia.ejercicios.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _TarjetaEjercicio(numero: i + 1, plan: dia.ejercicios[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaEjercicio extends StatelessWidget {
  const _TarjetaEjercicio({required this.numero, required this.plan});

  final int numero;
  final EjercicioPlanificado plan;

  @override
  Widget build(BuildContext context) {
    final indicaciones = plan.indicaciones?.trim() ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colores.verdeClaro,
                  foregroundColor: Colores.verdeOscuro,
                  child: Text(
                    '$numero',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.ejercicio.nombre,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        plan.ejercicio.grupoMuscular,
                        style: const TextStyle(fontSize: 13, color: Colores.gris),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Cifra('Series', '${plan.series}'),
                const SizedBox(width: 6),
                _Cifra('Reps', plan.repeticiones),
                const SizedBox(width: 6),
                _Cifra('Peso', formatoKg(plan.pesoKg)),
                const SizedBox(width: 6),
                _Cifra(
                  'Descanso',
                  plan.descansoSeg == null ? '—' : formatoDescanso(plan.descansoSeg!),
                ),
              ],
            ),
            if (indicaciones.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 15, height: 1.4),
                  children: [
                    const TextSpan(
                      text: 'Indicación: ',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: indicaciones),
                  ],
                ),
              ),
            ],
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
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: Colores.fondo,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              etiqueta,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colores.gris,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valor,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
