// Piezas de interfaz que se repiten en varias pantallas.

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../datos/modelos.dart';
import '../formato.dart';
import '../tema.dart';

// ------------------------------------------------------------------ Errores

String traducirError(Object error) {
  if (error is AuthException) {
    final m = error.message.toLowerCase();
    if (m.contains('invalid login')) return 'Correo o contraseña incorrectos.';
    if (m.contains('database error')) {
      return 'Este correo no está invitado. Pide a tu kinesióloga que te '
          'registre con este mismo correo.';
    }
    if (m.contains('already')) {
      return 'Ya existe una cuenta con este correo. Inicia sesión.';
    }
    if (m.contains('not confirmed')) {
      return 'Falta confirmar el correo. Revisa que «Confirm email» esté '
          'desactivado en Supabase.';
    }
    if (m.contains('password')) {
      return 'La contraseña no es válida. Usa al menos 8 caracteres.';
    }
    return 'No se pudo iniciar sesión: ${error.message}';
  }
  if (error is PostgrestException) {
    switch (error.code) {
      case '23505':
        return 'Ya existe un registro con ese dato (por ejemplo, el mismo '
            'correo o el mismo nombre de ejercicio).';
      case '42501':
        return 'No tienes permiso para hacer esto.';
      case '23514':
        return 'Algún valor está fuera de rango. Revisa los datos.';
      case '23503':
        return 'No se puede eliminar porque se está usando en otro registro.';
      case 'PGRST205':
      case 'PGRST200':
      case '42P01':
        return 'La base de datos no está al día con esta versión de la app. '
            'Avisa a tu kinesióloga.';
    }
    return 'No se pudo completar la operación: ${error.message}';
  }
  final texto = error.toString();
  if (texto.contains('SocketException') ||
      texto.contains('Failed to fetch') ||
      texto.contains('ClientException')) {
    return 'Sin conexión. Revisa tu internet e intenta de nuevo.';
  }
  return 'Ocurrió un error: $texto';
}

void mostrarError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(traducirError(error))));
}

void mostrarAviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  required String accion,
}) async {
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(accion),
        ),
      ],
    ),
  );
  return respuesta ?? false;
}

// ----------------------------------------------------------------- Diseño

/// Limita el ancho del contenido en pantallas grandes.
class Ancho extends StatelessWidget {
  const Ancho({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: child,
      ),
    );
  }
}

/// Botón principal fijo abajo de la pantalla.
class BarraInferior extends StatelessWidget {
  const BarraInferior({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}

class Cargando extends StatelessWidget {
  const Cargando({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class ErrorConReintento extends StatelessWidget {
  const ErrorConReintento({
    super.key,
    required this.error,
    required this.alReintentar,
    this.extra,
  });

  final Object error;
  final VoidCallback alReintentar;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colores.gris),
            const SizedBox(height: 12),
            Text(
              error is String ? error as String : traducirError(error),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: alReintentar,
              child: const Text('Reintentar'),
            ),
            if (extra != null) ...[const SizedBox(height: 8), extra!],
          ],
        ),
      ),
    );
  }
}

class MensajeVacio extends StatelessWidget {
  const MensajeVacio({super.key, required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        children: [
          Icon(icono, size: 44, color: Colores.gris),
          const SizedBox(height: 12),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Colores.gris),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta blanca con título y, opcionalmente, una acción a la derecha.
class Seccion extends StatelessWidget {
  const Seccion({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.accion,
    required this.child,
  });

  final String titulo;
  final String? subtitulo;
  final Widget? accion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitulo != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitulo!,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colores.gris,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (accion != null) accion!,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

/// Etiqueta pequeña de color (por ejemplo «Aún no crea su cuenta»).
class Etiqueta extends StatelessWidget {
  const Etiqueta(
    this.texto, {
    super.key,
    this.fondo = Colores.verdeClaro,
    this.color = Colores.verdeOscuro,
  });

  final String texto;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Recuadro de aviso (cuidados, errores o información).
class Aviso extends StatelessWidget {
  const Aviso(
    this.texto, {
    super.key,
    this.icono = Icons.info_outline,
    this.fondo = Colores.verdeSuave,
    this.color = Colores.verdeOscuro,
  });

  const Aviso.cuidado(this.texto, {super.key})
      : icono = Icons.warning_amber_rounded,
        fondo = Colores.cuidadoFondo,
        color = Colores.cuidadoTexto;

  const Aviso.error(this.texto, {super.key})
      : icono = Icons.error_outline,
        fondo = Colores.rojoFondo,
        color = Colores.rojoTexto;

  final String texto;
  final IconData icono;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(fontSize: 15, height: 1.4, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dato con su etiqueta arriba (Edad, Peso, etc.).
class Dato extends StatelessWidget {
  const Dato(this.etiqueta, this.valor, {super.key});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(
            fontSize: 13,
            color: Colores.gris,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------- Dolor

class ColoresDolor {
  const ColoresDolor(this.fondo, this.texto, this.fuerte);

  final Color fondo;
  final Color texto;
  final Color fuerte;
}

ColoresDolor coloresDolor(int dolor) {
  if (dolor >= 7) {
    return const ColoresDolor(
      Colores.rojoFondo,
      Colores.rojoTexto,
      Colores.rojoFuerte,
    );
  }
  if (dolor >= 4) {
    return const ColoresDolor(
      Colores.ambarFondo,
      Colores.ambarTexto,
      Colores.ambarFuerte,
    );
  }
  return const ColoresDolor(Colores.verdeClaro, Colores.verdeOscuro, Colores.verde);
}

class InsigniaDolor extends StatelessWidget {
  const InsigniaDolor({super.key, required this.dolor, this.prefijo = 'Dolor '});

  final int dolor;
  final String prefijo;

  @override
  Widget build(BuildContext context) {
    final c = coloresDolor(dolor);
    return Etiqueta('$prefijo$dolor', fondo: c.fondo, color: c.texto);
  }
}

/// Botones del 0 al 10 para elegir el dolor.
class SelectorDolor extends StatelessWidget {
  const SelectorDolor({super.key, required this.valor, required this.alCambiar});

  final int? valor;
  final ValueChanged<int> alCambiar;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, medidas) {
        final ancho = ((medidas.maxWidth - 5 * 6) / 6).floorToDouble();
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var n = 0; n <= 10; n++)
              SizedBox(
                width: ancho,
                height: 48,
                child: _BotonDolor(
                  numero: n,
                  activo: valor == n,
                  alTocar: () => alCambiar(n),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BotonDolor extends StatelessWidget {
  const _BotonDolor({
    required this.numero,
    required this.activo,
    required this.alTocar,
  });

  final int numero;
  final bool activo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = coloresDolor(numero);
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(
        color: activo ? c.fuerte : Colores.bordeCampo,
        width: activo ? 2 : 1.5,
      ),
    );
    return Semantics(
      button: true,
      selected: activo,
      label: 'Dolor $numero',
      excludeSemantics: true,
      child: Material(
        color: activo ? c.fuerte : Colors.white,
        shape: forma,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Center(
            child: Text(
              '$numero',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: activo ? Colors.white : Colores.tinta,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- Campos

/// Campo con botones − y + (series, repeticiones, peso).
class Paso extends StatelessWidget {
  const Paso({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.alMenos,
    this.alMas,
    this.alTocarValor,
    this.grande = false,
  });

  final String etiqueta;
  final String valor;
  final VoidCallback? alMenos;
  final VoidCallback? alMas;

  /// Si existe, tocar el número permite escribirlo.
  final VoidCallback? alTocarValor;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: etiqueta,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: alMenos,
            icon: const Icon(Icons.remove),
            tooltip: 'Menos',
          ),
          Flexible(
            child: InkWell(
              onTap: alTocarValor,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    valor,
                    style: TextStyle(
                      fontSize: grande ? 22 : 18,
                      fontWeight: FontWeight.w700,
                      decoration:
                          alTocarValor == null ? null : TextDecoration.underline,
                      decorationStyle: TextDecorationStyle.dotted,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: alMas,
            icon: const Icon(Icons.add),
            tooltip: 'Más',
          ),
        ],
      ),
    );
  }
}

/// Campo de fecha que abre el calendario.
class CampoFecha extends StatelessWidget {
  const CampoFecha({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.alCambiar,
    required this.primera,
    required this.ultima,
    this.inicial,
  });

  final String etiqueta;
  final DateTime? valor;
  final ValueChanged<DateTime> alCambiar;
  final DateTime primera;
  final DateTime ultima;
  final DateTime? inicial;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final elegida = await showDatePicker(
          context: context,
          initialDate: valor ?? inicial ?? ultima,
          firstDate: primera,
          lastDate: ultima,
        );
        if (elegida != null) alCambiar(elegida);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(
          valor == null ? 'Sin fecha' : fechaCorta(valor!),
          style: TextStyle(
            fontSize: 16,
            color: valor == null ? Colores.gris : Colores.tinta,
          ),
        ),
      ),
    );
  }
}

/// Femenino / Masculino / Otro.
class SelectorSexo extends StatelessWidget {
  const SelectorSexo({super.key, required this.valor, required this.alCambiar});

  final String? valor;
  final ValueChanged<String?> alCambiar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<String>(
        segments: [
          for (final entrada in textoSexo.entries)
            ButtonSegment(value: entrada.key, label: Text(entrada.value)),
        ],
        selected: valor == null ? <String>{} : {valor!},
        emptySelectionAllowed: true,
        showSelectedIcon: false,
        onSelectionChanged: (seleccion) =>
            alCambiar(seleccion.isEmpty ? null : seleccion.first),
      ),
    );
  }
}

/// Logo provisorio de la app.
/// Una prueba específica: capacidad, prueba, resultado y observaciones.
class TarjetaPrueba extends StatelessWidget {
  const TarjetaPrueba({super.key, required this.prueba});

  final PruebaEspecifica prueba;

  @override
  Widget build(BuildContext context) {
    final pr = prueba;
    final obs = pr.observaciones?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colores.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  pr.nombre,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              if (pr.resultado != null) ...[
                const SizedBox(width: 8),
                Text(
                  pr.resultado!,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colores.verdeOscuro,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            pr.capacidadTexto,
            style: const TextStyle(fontSize: 13, color: Colores.gris),
          ),
          if (obs.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(obs, style: const TextStyle(fontSize: 14, height: 1.35)),
          ],
        ],
      ),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colores.verde,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.fitness_center, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KineFit',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              'Prototipo',
              style: TextStyle(fontSize: 13, color: Colores.gris),
            ),
          ],
        ),
      ],
    );
  }
}
