import 'package:flutter/material.dart';

import '../datos/repositorio.dart';
import '../tema.dart';
import '../widgets/comunes.dart';

/// Tipo y versión del texto que acepta el paciente.
/// Si cambias el texto, cambia también la versión: la app volverá a pedir
/// la aceptación a todos los pacientes.
const tipoConsentimiento = 'prototipo';
const versionConsentimiento = '2026-12-04';

const _puntos = <(IconData, String)>[
  (
    Icons.science_outlined,
    'Kine Rutine es una versión de prueba (prototipo). Puede tener errores y '
        'va a cambiar con lo que aprendamos de tu experiencia.',
  ),
  (
    Icons.health_and_safety_outlined,
    'No reemplaza la atención de tu kinesióloga. Si sientes dolor fuerte o '
        'algo no anda bien, detén el ejercicio y avísale.',
  ),
  (
    Icons.edit_note,
    'Usa datos de ejemplo: no necesitas ingresar tu peso, estatura ni fecha '
        'de nacimiento reales, y no escribas información de salud real en los '
        'comentarios.',
  ),
  (
    Icons.visibility_outlined,
    'Lo que registres lo ven tu kinesióloga y el equipo que desarrolla la '
        'app, solo para mejorarla. No se comparte con nadie más.',
  ),
  (
    Icons.cloud_outlined,
    'Los datos se guardan en Supabase, un servicio externo con servidores '
        'fuera de Chile.',
  ),
  (
    Icons.delete_outline,
    'Al terminar la prueba, los datos se borran.',
  ),
  (
    Icons.logout,
    'Puedes dejar de participar cuando quieras: avísale a tu kinesióloga y se '
        'eliminarán tu cuenta y tus datos.',
  ),
];

/// Muestra [child] solo si el paciente ya aceptó la versión vigente del
/// texto. Si no, muestra primero la pantalla de aceptación.
class CompuertaConsentimiento extends StatefulWidget {
  const CompuertaConsentimiento({super.key, required this.child});

  final Widget child;

  @override
  State<CompuertaConsentimiento> createState() => _CompuertaConsentimientoState();
}

class _CompuertaConsentimientoState extends State<CompuertaConsentimiento> {
  late Future<bool> _acepto;
  bool _recienAceptado = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    _acepto = Repo.aceptoConsentimiento(tipoConsentimiento, versionConsentimiento);
  }

  @override
  Widget build(BuildContext context) {
    if (_recienAceptado) return widget.child;
    return FutureBuilder<bool>(
      future: _acepto,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Scaffold(body: Cargando());
        }
        if (estado.hasError) {
          return Scaffold(
            body: ErrorConReintento(
              error: estado.error!,
              alReintentar: () => setState(_cargar),
              extra: TextButton(
                onPressed: Repo.cerrarSesion,
                child: const Text('Cerrar sesión'),
              ),
            ),
          );
        }
        if (estado.data == true) return widget.child;
        return PantallaConsentimiento(
          alAceptar: () => setState(() => _recienAceptado = true),
        );
      },
    );
  }
}

/// Texto de participación en la prueba, con la casilla para aceptarlo.
class PantallaConsentimiento extends StatefulWidget {
  const PantallaConsentimiento({super.key, required this.alAceptar});

  final VoidCallback alAceptar;

  @override
  State<PantallaConsentimiento> createState() => _PantallaConsentimientoState();
}

class _PantallaConsentimientoState extends State<PantallaConsentimiento> {
  bool _acepto = false;
  bool _guardando = false;

  Future<void> _aceptar() async {
    setState(() => _guardando = true);
    try {
      await Repo.aceptarConsentimiento(tipoConsentimiento, versionConsentimiento);
      if (!mounted) return;
      widget.alAceptar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Ancho(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            children: [
              const Logo(),
              const SizedBox(height: 28),
              const Text(
                'Antes de empezar',
                style: TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Estás participando en la prueba de Kine Rutine. Lee estos puntos; '
                'toma un minuto.',
                style: TextStyle(fontSize: 16, color: Colores.gris, height: 1.4),
              ),
              const SizedBox(height: 20),
              for (final (icono, texto) in _puntos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colores.verdeClaro,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icono, size: 20, color: Colores.verdeOscuro),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          texto,
                          style: const TextStyle(fontSize: 16, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Card(
                child: CheckboxListTile(
                  value: _acepto,
                  onChanged: _guardando
                      ? null
                      : (valor) => setState(() => _acepto = valor ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Leí y acepto participar en la prueba',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _acepto && !_guardando ? _aceptar : null,
                child: Text(_guardando ? 'Guardando…' : 'Continuar'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _guardando ? null : Repo.cerrarSesion,
                child: const Text('No acepto: cerrar sesión'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Versión del texto: $versionConsentimiento',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colores.gris),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
