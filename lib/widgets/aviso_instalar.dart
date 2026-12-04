import 'package:flutter/material.dart';

import '../instalacion/instalacion.dart';
import '../tema.dart';

/// Recuadro que invita a instalar la app en el celular.
///
/// - Chrome y Edge: el botón «Instalar» abre el diálogo de instalación.
/// - iPhone y otros navegadores: «Cómo instalar» muestra los pasos.
/// - No aparece si la app ya se abrió desde su ícono o si la persona
///   eligió «Ahora no».
class AvisoInstalar extends StatefulWidget {
  const AvisoInstalar({super.key});

  @override
  State<AvisoInstalar> createState() => _AvisoInstalarState();
}

class _AvisoInstalarState extends State<AvisoInstalar> {
  static const _claveCerrado = 'kine_aviso_instalar_cerrado';

  bool _cerrado = false;
  bool _instalable = false;

  @override
  void initState() {
    super.initState();
    _cerrado = Instalacion.leer(_claveCerrado) == '1';
    _instalable = Instalacion.instalable;
    Instalacion.escuchar(_actualizar);
  }

  @override
  void dispose() {
    Instalacion.dejarDeEscuchar(_actualizar);
    super.dispose();
  }

  void _actualizar() {
    if (mounted) setState(() => _instalable = Instalacion.instalable);
  }

  void _cerrar() {
    Instalacion.guardar(_claveCerrado, '1');
    setState(() => _cerrado = true);
  }

  Future<void> _instalar() async {
    final aceptado = await Instalacion.instalar();
    if (!mounted) return;
    if (aceptado) {
      _cerrar();
    } else {
      setState(() => _instalable = Instalacion.instalable);
    }
  }

  void _mostrarPasos(String sistema) {
    final pasos = sistema == 'ios'
        ? const [
            'Abre este link en Safari. Si lo abriste desde WhatsApp u otra app, '
                'toca «Abrir en Safari».',
            'Toca el botón Compartir (el cuadrado con una flecha hacia arriba). '
                'En iOS 26 está en el menú ··· junto a la dirección.',
            'Elige «Agregar a inicio» y toca «Agregar».',
          ]
        : const [
            'Abre este link en Chrome. Si lo abriste desde WhatsApp u otra app, '
                'toca ⋮ y elige «Abrir en Chrome».',
            'Toca el menú ⋮, arriba a la derecha.',
            'Elige «Instalar app» o «Agregar a la pantalla principal».',
          ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Instala Kine Rutine',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Quedará un ícono en tu pantalla de inicio y se abrirá como '
                'cualquier app.',
                style: TextStyle(fontSize: 15, color: Colores.gris),
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < pasos.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: Colores.verdeClaro,
                        foregroundColor: Colores.verdeOscuro,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          pasos[i],
                          style: const TextStyle(fontSize: 16, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Entendido'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cerrado || Instalacion.enModoApp) return const SizedBox.shrink();
    final sistema = Instalacion.sistema;
    // En el computador solo se muestra si el navegador permite instalar.
    if (!_instalable && sistema == 'otro') return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        color: Colores.verdeSuave,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFBFE0D6)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.install_mobile, color: Colores.verdeOscuro),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Instala Kine Rutine en tu celular',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colores.tinta,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ábrela desde un ícono, como cualquier app.',
                          style: TextStyle(fontSize: 14, color: Colores.verdeOscuro),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _cerrar,
                    child: const Text('Ahora no'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
                    onPressed: _instalable ? _instalar : () => _mostrarPasos(sistema),
                    child: Text(_instalable ? 'Instalar' : 'Cómo instalar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
