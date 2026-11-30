import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../core/api/api_exception.dart';
import '../../core/format/formato.dart';
import '../../core/security/autorizacion_biometrica.dart';
import '../../core/session/session_controller.dart';
import '../../data/models/cuenta.dart';
import '../../data/repositories/cuenta_repository.dart';
import '../../shared/widgets/estados.dart';

class CuentaPage extends StatefulWidget {
  const CuentaPage({super.key});

  @override
  State<CuentaPage> createState() => _CuentaPageState();
}

class _CuentaPageState extends State<CuentaPage> {
  late Future<Saldo> _saldo = _consultar();
  late Future<(bool, bool)> _huella = _consultarHuella();
  bool _actualizandoHuella = false;

  Future<(bool, bool)> _consultarHuella() async {
    final biometria = context.read<AutorizacionBiometrica>();
    final clienteId = context.read<SessionController>().sesion!.clienteId;
    return (await biometria.disponible(), await biometria.activada(clienteId));
  }

  Future<void> _desactivarHuella() async {
    final clienteId = context.read<SessionController>().sesion!.clienteId;
    try {
      await context.read<AutorizacionBiometrica>().desactivar(clienteId);
      if (mounted) {
        setState(() => _huella = _consultarHuella());
      }
    } on PlatformException catch (error) {
      _mensaje(error.message ?? 'No se pudo desactivar la huella.');
    }
  }

  Future<void> _activarHuella() async {
    final clienteId = context.read<SessionController>().sesion!.clienteId;
    final biometria = context.read<AutorizacionBiometrica>();
    final cuentaRepository = context.read<CuentaRepository>();
    setState(() => _actualizandoHuella = true);
    final codigo = TextEditingController();
    try {
      final formulario = GlobalKey<FormState>();
      final confirmado = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.shield_outlined),
          title: const Text('Confirma con tu app autenticadora'),
          content: Form(
            key: formulario,
            child: TextFormField(
              controller: codigo,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Código de 6 dígitos',
                helperText: 'Confirma que eres tú antes de activar la huella.',
                counterText: '',
              ),
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (valor) =>
                  valor != null && RegExp(r'^\d{6}$').hasMatch(valor)
                  ? null
                  : 'Escribe los 6 dígitos',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formulario.currentState!.validate()) {
                  Navigator.pop(context, codigo.text);
                }
              },
              child: const Text('Verificar'),
            ),
          ],
        ),
      );
      if (confirmado == null || !mounted) {
        return;
      }
      final tieneSecreto = await biometria.tieneSecreto(clienteId);
      if (!mounted) {
        return;
      }
      if (tieneSecreto) {
        await cuentaRepository.verificarSegundoFactor(confirmado);
      } else {
        final secreto = await cuentaRepository.obtenerSecretoParaDispositivo(
          confirmado,
        );
        await biometria.guardarSecreto(clienteId, secreto);
      }
      await biometria.activar(clienteId);
    } on ApiException catch (error) {
      _mensaje(error.mensajeCompleto);
    } on StateError catch (error) {
      _mensaje(error.message.toString());
    } on PlatformException catch (error) {
      _mensaje(
        error.message ?? 'No se pudo configurar la huella en este dispositivo.',
      );
    } finally {
      codigo.dispose();
      if (mounted) {
        setState(() {
          _actualizandoHuella = false;
          _huella = _consultarHuella();
        });
      }
    }
  }

  void _mensaje(String texto) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(texto)));
    }
  }

  Future<Saldo> _consultar() {
    final cuenta = context.read<SessionController>().sesion!.numeroCuenta;
    return context.read<CuentaRepository>().consultarSaldo(cuenta);
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Tendrás que escribir tu correo y contraseña para volver a entrar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      await context.read<SessionController>().cerrarSesion();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SessionController>().sesion;
    final tema = Theme.of(context);
    if (sesion == null) {
      return const SizedBox.shrink();
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: RefreshIndicator(
        onRefresh: () async {
          final futuro = _consultar();
          setState(() => _saldo = futuro);
          await futuro.catchError(
            (_) => const Saldo(numeroCuenta: '', saldo: 0),
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ContenidoCentrado(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sesion.nombreCompleto,
                            style: tema.textTheme.titleLarge,
                          ),
                          Text(sesion.correo, style: tema.textTheme.bodyMedium),
                          const SizedBox(height: 16),
                          Text(
                            'Saldo disponible',
                            style: tema.textTheme.labelLarge,
                          ),
                          FutureBuilder<Saldo>(
                            future: _saldo,
                            builder: (context, foto) {
                              if (foto.hasError) {
                                return const Text(
                                  'No se pudo consultar el saldo',
                                );
                              }
                              return Text(
                                foto.hasData
                                    ? Formato.moneda(foto.data!.saldo)
                                    : 'Consultando…',
                                style: tema.textTheme.displaySmall?.copyWith(
                                  color: tema.colorScheme.primary,
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Cuenta ${Formato.enmascarar(sesion.numeroCuenta)}',
                            style: tema.textTheme.bodyMedium,
                          ),
                          if (sesion.ultimoAcceso != null)
                            Text(
                              'Último acceso: ${Formato.fecha(sesion.ultimoAcceso)}',
                              style: tema.textTheme.bodySmall,
                            ),
                          Text(
                            'Tu sesión vence: ${Formato.fechaHora(sesion.expiraEn)}',
                            style: tema.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.shield_outlined),
                          title: const Text('Código de seguridad para pagos'),
                          subtitle: Text(
                            sesion.segundoFactorActivo
                                ? 'Google Authenticator está activo'
                                : 'Activa tu app autenticadora',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(Rutas.segundoFactor),
                        ),
                        FutureBuilder<(bool, bool)>(
                          future: _huella,
                          builder: (context, foto) {
                            final (disponible, activa) =
                                foto.data ?? (false, false);
                            if (!disponible) {
                              return const SizedBox.shrink();
                            }
                            return SwitchListTile(
                              secondary: const Icon(Icons.fingerprint),
                              title: const Text(
                                'Pagar con huella en este celular',
                              ),
                              subtitle: Text(
                                activa
                                    ? 'Activa: tus pagos se autorizan con tu huella'
                                    : 'Confirma un código de Google Authenticator para activarla',
                              ),
                              value: activa,
                              onChanged: _actualizandoHuella
                                  ? null
                                  : (valor) => valor
                                        ? _activarHuella()
                                        : _desactivarHuella(),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.logout,
                            color: tema.colorScheme.error,
                          ),
                          title: Text(
                            'Cerrar sesión',
                            style: TextStyle(color: tema.colorScheme.error),
                          ),
                          onTap: _cerrarSesion,
                        ),
                      ],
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
