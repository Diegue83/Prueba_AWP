import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gestopago_app/app/router.dart';
import 'package:gestopago_app/core/session/session_controller.dart';
import 'package:gestopago_app/data/models/sesion.dart';
import 'package:gestopago_app/data/models/producto.dart';
import 'package:gestopago_app/data/repositories/auth_repository.dart';
import 'package:gestopago_app/features/auth/login_page.dart';
import 'package:gestopago_app/features/cuenta/segundo_factor_page.dart';
import 'package:gestopago_app/features/pago/flujo_pago.dart';
import 'package:gestopago_app/features/pago/referencia_page.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import '../core/session_controller_test.dart';
import '../data/modelos_test.dart';

class AuthRepositoryFalso extends Mock implements AuthRepository {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es_MX');
  });

  testWidgets('el login valida los campos antes de llamar al backend', (
    tester,
  ) async {
    final sesion = SessionController(almacen: AlmacenEnMemoria());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: sesion,
        child: const MaterialApp(home: LoginPage()),
      ),
    );

    await tester.tap(find.text('Iniciar sesión'));
    await tester.pump();

    expect(find.text('Escribe tu correo'), findsOneWidget);
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
    sesion.dispose();
  });

  testWidgets('el login adapta su composición a escritorio', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sesion = SessionController(almacen: AlmacenEnMemoria());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: sesion,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tus pagos, con claridad y control.'), findsOneWidget);
    expect(find.text('Accede a tu cuenta para continuar.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    sesion.dispose();
  });

  testWidgets('el login redirige a activar 2FA antes de permitir usar la app', (
    tester,
  ) async {
    final auth = AuthRepositoryFalso();
    when(
      () => auth.iniciarSesion(
        correo: any(named: 'correo'),
        contrasena: any(named: 'contrasena'),
      ),
    ).thenAnswer(
      (_) async => Sesion(
        clienteId: 7,
        nombreCompleto: 'Zayda Vargas',
        correo: 'zayda@correo.com',
        numeroCuenta: '1000000001',
        token: 'jwt',
        expiraEn: DateTime.now().add(const Duration(minutes: 30)),
        segundoFactorActivo: false,
      ),
    );
    final sesion = SessionController(almacen: AlmacenEnMemoria())..auth = auth;
    await sesion.iniciarSesion(
      correo: 'zayda@correo.com',
      contrasena: 'Segura123',
    );
    final router = crearRouter(sesion);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: sesion,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SegundoFactorPage), findsOneWidget);
    expect(
      find.text(
        'Antes de continuar, activa el código de seguridad para autorizar pagos. '
        'Escanea el QR con Google Authenticator u otra app compatible.',
      ),
      findsOneWidget,
    );
    router.dispose();
    sesion.dispose();
  });

  group('referencia', () {
    final producto = Producto.desdeJson(
      productoJson(tipoFront: 2, tipoReferencia: 'b', precio: 8),
    );

    Future<void> abrir(WidgetTester tester, {Producto? articulo}) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: Rutas.referencia,
        routes: [
          GoRoute(
            path: Rutas.referencia,
            builder: (_, _) => ReferenciaPage(producto: articulo ?? producto),
          ),
          GoRoute(
            path: Rutas.confirmar,
            builder: (_, state) => Scaffold(
              body: Text(
                (state.extra as FlujoPago).referencia ?? 'sin referencia',
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
    }

    Future<void> capturar(WidgetTester tester, String referencia) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Referencia del recibo'),
        referencia,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirma la referencia'),
        referencia,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Importe a pagar'),
        '250',
      );
      await tester.tap(find.text('Revisar y confirmar'));
      await tester.pumpAndSettle();
    }

    testWidgets('al perder foco solo muestra el error del campo visitado', (
      tester,
    ) async {
      await abrir(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Referencia del recibo'),
        'ab',
      );
      await tester.tap(
        find.widgetWithText(TextFormField, 'Confirma la referencia'),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Entre 4 y 40 caracteres: letras, números y guiones'),
        findsOneWidget,
      );
      expect(
        find.text('Escribe un importe válido, con máximo dos decimales'),
        findsNothing,
      );
    });

    testWidgets('una referencia válida continúa sin verificación previa', (
      tester,
    ) async {
      await abrir(tester);

      await capturar(tester, 'abc-1234');

      expect(find.text('ABC-1234'), findsOneWidget);
      expect(find.text('Verificar referencia'), findsNothing);
    });

    testWidgets('el formato inválido sigue bloqueando el avance', (
      tester,
    ) async {
      await abrir(tester);

      await capturar(tester, 'ab');

      expect(
        find.text('Entre 4 y 40 caracteres: letras, números y guiones'),
        findsOneWidget,
      );
      expect(find.text('Verificar referencia'), findsNothing);
    });

    testWidgets('artículos sin referencia continúan con referencia nula', (
      tester,
    ) async {
      final canjeable = Producto.desdeJson(productoJson(categoria: 10));
      await abrir(tester, articulo: canjeable);

      expect(find.text('Este artículo no requiere referencia'), findsOneWidget);
      expect(find.text('Referencia del recibo'), findsNothing);

      await tester.tap(find.text('Revisar y confirmar'));
      await tester.pumpAndSettle();

      expect(find.text('sin referencia'), findsOneWidget);
    });
  });
}
