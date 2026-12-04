import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../tema.dart';
import '../widgets/aviso_instalar.dart';
import '../widgets/comunes.dart';
import 'consentimiento.dart';
import 'kine/pacientes.dart';
import 'paciente/inicio.dart';

/// Se muestra si todavía no se pegaron los datos de Supabase en config.dart.
class FaltaConfiguracion extends StatelessWidget {
  const FaltaConfiguracion({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Falta conectar Supabase.\n\n'
            'Abre lib/config.dart y pega la Project URL y la Publishable key '
            'de tu proyecto (paso 6 de la guía). Después vuelve a ejecutar '
            'la app.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, height: 1.5),
          ),
        ),
      ),
    );
  }
}

/// Decide qué mostrar según la sesión: acceso, kinesióloga o paciente.
class PuertaDeEntrada extends StatefulWidget {
  const PuertaDeEntrada({super.key});

  @override
  State<PuertaDeEntrada> createState() => _PuertaDeEntradaState();
}

class _PuertaDeEntradaState extends State<PuertaDeEntrada> {
  StreamSubscription<AuthState>? _suscripcion;
  String? _uid;
  Future<Perfil?>? _perfil;

  @override
  void initState() {
    super.initState();
    _revisarSesion();
    _suscripcion = Supabase.instance.client.auth.onAuthStateChange.listen(
      (_) {
        if (mounted) setState(_revisarSesion);
      },
      onError: (Object _) {},
    );
  }

  void _revisarSesion() {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid != _uid) {
      _uid = uid;
      _perfil = uid == null ? null : Repo.miPerfil();
    }
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_uid == null) return const PantallaAcceso();
    return FutureBuilder<Perfil?>(
      future: _perfil,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Scaffold(body: Cargando());
        }
        final perfil = estado.data;
        if (estado.hasError || perfil == null) {
          return Scaffold(
            body: ErrorConReintento(
              error: estado.error ?? 'No encontramos tu perfil.',
              alReintentar: () => setState(() => _perfil = Repo.miPerfil()),
              extra: TextButton(
                onPressed: Repo.cerrarSesion,
                child: const Text('Cerrar sesión'),
              ),
            ),
          );
        }
        return perfil.esKinesiologa
            ? KinePacientes(perfil: perfil)
            : CompuertaConsentimiento(
                key: ValueKey(perfil.id),
                child: PacienteInicio(perfil: perfil),
              );
      },
    );
  }
}

/// Inicio de sesión y creación de contraseña.
class PantallaAcceso extends StatefulWidget {
  const PantallaAcceso({super.key});

  @override
  State<PantallaAcceso> createState() => _PantallaAccesoState();
}

class _PantallaAccesoState extends State<PantallaAcceso> {
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _clave2 = TextEditingController();
  bool _crear = false;
  bool _ocupado = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    _clave2.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final correo = _correo.text.trim();
    final clave = _clave.text;
    String? problema;
    if (!correo.contains('@') || !correo.contains('.')) {
      problema = 'Escribe un correo válido.';
    } else if (_crear && clave.length < 8) {
      problema = 'La contraseña debe tener al menos 8 caracteres.';
    } else if (_crear && clave != _clave2.text) {
      problema = 'Las contraseñas no coinciden.';
    } else if (clave.isEmpty) {
      problema = 'Escribe tu contraseña.';
    }
    if (problema != null) {
      setState(() => _error = problema);
      return;
    }

    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      if (_crear) {
        await Repo.crearCuenta(correo, clave);
      } else {
        await Repo.iniciarSesion(correo, clave);
      }
      // PuertaDeEntrada cambia de pantalla sola al detectar la sesión.
    } catch (e) {
      if (mounted) setState(() => _error = traducirError(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _cambiarModo() {
    setState(() {
      _crear = !_crear;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Ancho(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
            children: [
              const Logo(),
              const SizedBox(height: 24),
              const AvisoInstalar(),
              const SizedBox(height: 16),
              Text(
                _crear ? 'Crea tu contraseña' : 'Tu entrenamiento, siempre a mano',
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _crear
                    ? 'Usa el mismo correo que le diste a tu kinesióloga. Así '
                        'verás la rutina que preparó para ti.'
                    : 'Inicia sesión para ver tu rutina o a tus pacientes.',
                style: const TextStyle(fontSize: 16, color: Colores.gris),
              ),
              const SizedBox(height: 28),
              AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _correo,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Correo'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _clave,
                      obscureText: true,
                      autofillHints: [
                        _crear ? AutofillHints.newPassword : AutofillHints.password,
                      ],
                      textInputAction:
                          _crear ? TextInputAction.next : TextInputAction.done,
                      onSubmitted: _crear ? null : (_) => _enviar(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        helperText: _crear ? 'Mínimo 8 caracteres.' : null,
                      ),
                    ),
                    if (_crear) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _clave2,
                        obscureText: true,
                        onSubmitted: (_) => _enviar(),
                        decoration: const InputDecoration(
                          labelText: 'Repite la contraseña',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Aviso.error(_error!),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _ocupado ? null : _enviar,
                child: _ocupado
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(_crear ? 'Crear cuenta' : 'Entrar'),
              ),
              const SizedBox(height: 32),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _crear ? '¿Ya tienes cuenta?' : '¿Te registró tu kinesióloga?',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _crear
                            ? 'Vuelve para iniciar sesión.'
                            : 'Usa el mismo correo que le diste para crear tu '
                                'contraseña.',
                        style: const TextStyle(fontSize: 14, color: Colores.gris),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _ocupado ? null : _cambiarModo,
                        child: Text(_crear ? 'Iniciar sesión' : 'Crea tu contraseña'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
