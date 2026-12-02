import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/api/api_exception.dart';
import 'package:gestopago_app/data/models/cuenta.dart';
import 'package:gestopago_app/data/models/codigo_postal.dart';
import 'package:gestopago_app/data/repositories/auth_repository.dart';
import 'package:gestopago_app/data/repositories/catalogo_postal_repository.dart';
import 'package:gestopago_app/features/auth/registro_page.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class AuthRepositoryFalso extends Mock implements AuthRepository {}

class CatalogoPostalRepositoryFalso extends Mock
    implements CatalogoPostalRepository {}

void main() {
  late AuthRepositoryFalso auth;
  late CatalogoPostalRepositoryFalso postal;

  setUpAll(() => initializeDateFormatting('es_MX'));

  setUp(() {
    auth = AuthRepositoryFalso();
    postal = CatalogoPostalRepositoryFalso();
    when(() => auth.consultarNacionalidades()).thenAnswer(
      (_) async => const [Nacionalidad(clave: 'MEX', nombre: 'Mexicana')],
    );
    when(() => postal.consultar('37800')).thenAnswer(
      (_) async => const CodigoPostal(
        codigoPostal: '37800',
        municipio: 'Dolores Hidalgo',
        ciudad: 'Dolores Hidalgo',
        estado: 'Guanajuato',
        pais: 'México',
        colonias: ['Centro'],
      ),
    );
  });

  Future<void> abrir(
    WidgetTester tester, {
    Size viewport = const Size(700, 2600),
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: auth),
          Provider<CatalogoPostalRepository>.value(value: postal),
        ],
        child: const MaterialApp(home: RegistroPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> escribir(
    WidgetTester tester,
    String etiqueta,
    String valor,
  ) async {
    final campo = find.widgetWithText(TextFormField, etiqueta);
    await tester.ensureVisible(campo);
    await tester.enterText(campo, valor);
  }

  Future<void> elegir(
    WidgetTester tester,
    String etiqueta,
    String opcion,
  ) async {
    final campo = find.widgetWithText(
      DropdownButtonFormField<String>,
      etiqueta,
    );
    await tester.ensureVisible(campo);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcion).last);
    await tester.pumpAndSettle();
  }

  Future<void> continuar(WidgetTester tester) async {
    final boton = find.widgetWithText(FilledButton, 'Continuar').hitTestable();
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  Future<void> llenarDatosPersonales(WidgetTester tester) async {
    await escribir(tester, 'Nombre', 'Zayda');
    await escribir(tester, 'Apellido paterno', 'Vargas');
    await escribir(tester, 'Apellido materno', 'Vargas');
    await tester.tap(find.byIcon(Icons.calendar_today));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'OK'));
    await tester.pumpAndSettle();
    await elegir(tester, 'Sexo', 'Mujer');
    await elegir(tester, 'Estado civil', 'Soltero(a)');
    await elegir(tester, 'Nacionalidad', 'Mexicana');
  }

  testWidgets('no avanza mientras el paso tenga errores ni deja saltar pasos', (
    tester,
  ) async {
    await abrir(tester);

    await elegir(tester, 'Sexo', 'Mujer');
    expect(find.text('El nombre es obligatorio'), findsNothing);

    final indicadorPaso = find.text('Paso 1 de 6');
    final botonContinuar = find
        .widgetWithText(FilledButton, 'Continuar')
        .hitTestable();
    expect(
      tester.getCenter(botonContinuar).dx,
      greaterThan(tester.getCenter(indicadorPaso).dx),
    );

    await continuar(tester);

    expect(find.text('Paso 1 de 6'), findsOneWidget);
    expect(find.text('El nombre es obligatorio'), findsOneWidget);
    expect(find.text('Indica tu fecha de nacimiento'), findsOneWidget);
    await escribir(tester, 'Nombre', 'Zayda');
    await tester.pumpAndSettle();
    expect(find.text('El nombre es obligatorio'), findsNothing);

    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();

    expect(find.text('Paso 1 de 6'), findsOneWidget);
  });

  testWidgets(
    'recorre los pasos y un rechazo del backend regresa al paso del campo',
    (tester) async {
      when(() => auth.registrarCliente(any())).thenThrow(
        const ApiException(
          mensaje: 'No se pudo registrar',
          estatusHttp: 409,
          clave: 'CURP_DUPLICADA',
          detalles: ['curp: ya está registrada'],
        ),
      );
      await abrir(tester);

      await llenarDatosPersonales(tester);
      await continuar(tester);
      expect(find.text('Paso 2 de 6'), findsOneWidget);

      await escribir(tester, 'Calle', 'Av. Hidalgo');
      await escribir(tester, 'Número exterior', '12');
      await escribir(tester, 'Código postal', '37800');
      await tester.pumpAndSettle();
      expect(find.text('Alcaldía o municipio'), findsNothing);
      expect(find.text('Municipio'), findsOneWidget);
      expect(find.text('Ciudad'), findsNothing);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.widgetWithText(TextFormField, 'País'),
                matching: find.byType(TextField),
              ),
            )
            .readOnly,
        isTrue,
      );
      await elegir(tester, 'Colonia', 'Centro');
      await continuar(tester);

      await escribir(tester, 'CURP', 'VAVZ950312MGTRRY07');
      await escribir(tester, 'RFC con homoclave', 'VAVZ950312AB1');
      await continuar(tester);
      expect(find.text('Paso 4 de 6'), findsOneWidget);

      await escribir(tester, 'Correo electrónico', 'zayda@correo.com');
      await escribir(tester, 'Teléfono móvil', '4181234567');
      await continuar(tester);
      await elegir(tester, 'Ocupación', 'Profesionista');
      await elegir(tester, 'Empresa', 'Empresa privada');
      await escribir(tester, 'Ingreso mensual', '15000');
      await continuar(tester);
      expect(find.text('Paso 6 de 6'), findsOneWidget);

      await escribir(tester, 'Contraseña', 'Segura123');
      await tester.pump();
      expect(find.text('Seguridad: Fuerte'), findsOneWidget);
      await escribir(tester, 'Confirma tu contraseña', 'Segura123');
      final crear = find
          .widgetWithText(FilledButton, 'Crear mi cuenta')
          .hitTestable();
      await tester.ensureVisible(crear);
      await tester.tap(crear);
      await tester.pumpAndSettle();

      final enviado =
          verify(() => auth.registrarCliente(captureAny())).captured.single
              as Map<String, dynamic>;
      expect(enviado['curp'], 'VAVZ950312MGTRRY07');
      expect(enviado['sexo'], 'MUJER');
      expect((enviado['domicilio'] as Map)['codigoPostal'], '37800');
      expect((enviado['domicilio'] as Map)['municipio'], 'Dolores Hidalgo');
      expect((enviado['domicilio'] as Map).containsKey('ciudad'), isFalse);
      expect((enviado['domicilio'] as Map)['pais'], 'México');
      expect(enviado['ocupacion'], 'Profesionista');
      expect(enviado['empresa'], 'Empresa privada');
      expect(find.text('Paso 3 de 6'), findsOneWidget);
      expect(find.textContaining('curp: ya está registrada'), findsOneWidget);
    },
  );

  testWidgets(
    'deshabilita empresa para estudiante y desempleado',
    (tester) async {
      await abrir(tester);
      await llenarDatosPersonales(tester);
      await continuar(tester);

      await escribir(tester, 'Calle', 'Av. Hidalgo');
      await escribir(tester, 'Número exterior', '12');
      await escribir(tester, 'Código postal', '37800');
      await tester.pumpAndSettle();
      await elegir(tester, 'Colonia', 'Centro');
      await continuar(tester);

      await escribir(tester, 'CURP', 'VAVZ950312MGTRRY07');
      await escribir(tester, 'RFC con homoclave', 'VAVZ950312AB1');
      await continuar(tester);
      await escribir(tester, 'Correo electrónico', 'zayda@correo.com');
      await escribir(tester, 'Teléfono móvil', '4181234567');
      await continuar(tester);
      await elegir(tester, 'Empresa', 'Empresa privada');

      for (final ocupacion in ['Estudiante', 'Desempleado']) {
        await elegir(tester, 'Ocupación', ocupacion);
        final empresa = tester.widget<DropdownButtonFormField<String>>(
          find.widgetWithText(DropdownButtonFormField<String>, 'Empresa'),
        );
        expect(empresa.onChanged, isNull);
        expect(empresa.initialValue, isNull);
        expect(empresa.validator?.call(null), isNull);
      }

      expect(find.text('No aplica para esta ocupación'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'no sustituye el municipio por ciudad cuando falta en el código postal',
    (tester) async {
      when(() => postal.consultar('12345')).thenAnswer(
        (_) async => const CodigoPostal(
          codigoPostal: '12345',
          municipio: '',
          ciudad: 'Localidad',
          estado: 'Guanajuato',
          pais: 'México',
          colonias: ['Centro'],
        ),
      );
      await abrir(tester);
      await llenarDatosPersonales(tester);
      await continuar(tester);
      await escribir(tester, 'Código postal', '12345');
      await tester.pumpAndSettle();

      expect(find.text('Alcaldía o municipio'), findsNothing);
      expect(find.text('Municipio'), findsNothing);
      expect(find.text('Ciudad'), findsNothing);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.widgetWithText(TextFormField, 'País'),
                matching: find.byType(TextField),
              ),
            )
            .readOnly,
        isTrue,
      );
    },
  );

  testWidgets('el registro se adapta a una ventana web amplia', (tester) async {
    await abrir(tester, viewport: const Size(1440, 1000));

    expect(find.text('Datos personales'), findsOneWidget);
    expect(find.text('Paso 1 de 6'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
