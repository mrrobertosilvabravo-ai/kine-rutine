import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';

/// Crear un paciente nuevo o editar sus datos personales.
class FormPaciente extends StatefulWidget {
  const FormPaciente({super.key, this.paciente});

  final Paciente? paciente;

  @override
  State<FormPaciente> createState() => _FormPacienteState();
}

class _FormPacienteState extends State<FormPaciente> {
  late final TextEditingController _nombre;
  late final TextEditingController _correo;
  late final TextEditingController _estatura;
  late final TextEditingController _peso;
  late final TextEditingController _telefono;
  DateTime? _nacimiento;
  String? _sexo;
  bool _guardando = false;

  bool get _esNuevo => widget.paciente == null;
  bool get _correoEditable => !(widget.paciente?.tieneCuenta ?? false);

  @override
  void initState() {
    super.initState();
    final p = widget.paciente;
    _nombre = TextEditingController(text: p?.nombre ?? '');
    _correo = TextEditingController(text: p?.correo ?? '');
    _estatura = TextEditingController(
      text: p?.estaturaCm == null ? '' : numeroCorto(p!.estaturaCm!),
    );
    _peso = TextEditingController(
      text: p?.pesoKg == null ? '' : numeroCorto(p!.pesoKg!),
    );
    _telefono = TextEditingController(text: p?.telefono ?? '');
    _nacimiento = p?.fechaNacimiento;
    _sexo = p?.sexo;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _estatura.dispose();
    _peso.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    final correo = _correo.text.trim().toLowerCase();
    final estatura = leerNumero(_estatura.text);
    final peso = leerNumero(_peso.text);
    final telefono = _telefono.text.trim();

    String? problema;
    if (nombre.isEmpty) {
      problema = 'Escribe el nombre del paciente.';
    } else if (_correoEditable && (!correo.contains('@') || !correo.contains('.'))) {
      problema = 'Escribe un correo válido.';
    } else if (_estatura.text.trim().isNotEmpty &&
        (estatura == null || estatura < 50 || estatura > 250)) {
      problema = 'La estatura debe estar entre 50 y 250 cm.';
    } else if (_peso.text.trim().isNotEmpty &&
        (peso == null || peso < 20 || peso > 400)) {
      problema = 'El peso debe estar entre 20 y 400 kg.';
    }
    if (problema != null) {
      mostrarAviso(context, problema);
      return;
    }

    final datos = <String, dynamic>{
      'nombre': nombre,
      'fecha_nacimiento': _nacimiento == null ? null : fechaIso(_nacimiento!),
      'sexo': _sexo,
      'estatura_cm': estatura,
      'peso_kg': peso,
      'telefono': telefono.isEmpty ? null : telefono,
    };
    if (_correoEditable) datos['correo'] = correo;

    setState(() => _guardando = true);
    try {
      if (_esNuevo) {
        await Repo.crearPaciente(datos);
      } else {
        await Repo.actualizarPaciente(widget.paciente!.id, datos);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_esNuevo ? 'Nuevo paciente' : 'Editar datos')),
      body: Ancho(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre completo'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _correo,
              enabled: _correoEditable,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Correo',
                helperMaxLines: 2,
                helperText: _correoEditable
                    ? 'Con este correo tu paciente creará su contraseña. '
                        'Revísalo bien.'
                    : 'El paciente ya creó su cuenta: el correo no se puede '
                        'cambiar.',
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Datos personales',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Opcional. El paciente también puede completarlos.',
              style: TextStyle(fontSize: 14, color: Colores.gris),
            ),
            const SizedBox(height: 16),
            CampoFecha(
              etiqueta: 'Fecha de nacimiento',
              valor: _nacimiento,
              alCambiar: (f) => setState(() => _nacimiento = f),
              primera: DateTime(1920),
              ultima: DateTime.now(),
              inicial: DateTime(1990),
            ),
            const SizedBox(height: 16),
            const Text('Sexo', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SelectorSexo(
              valor: _sexo,
              alCambiar: (v) => setState(() => _sexo = v),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _estatura,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Estatura (cm)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _peso,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Peso (kg)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Teléfono'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: Text(_guardando ? 'Guardando…' : 'Guardar'),
            ),
            if (_esNuevo) ...[
              const SizedBox(height: 16),
              const Aviso(
                'Después avísale que entre a la app y toque «Crea tu '
                'contraseña» con este mismo correo.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
