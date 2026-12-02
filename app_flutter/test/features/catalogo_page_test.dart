import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/data/models/producto.dart';
import 'package:gestopago_app/data/repositories/catalogo_repository.dart';
import 'package:gestopago_app/features/catalogo/catalogo_page.dart';
import 'package:gestopago_app/shared/widgets/logo_servicio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class CatalogoRepositoryFalso extends Mock implements CatalogoRepository {}

void main() {
  testWidgets('los selectores filtran y mantienen la lista de servicios', (
    tester,
  ) async {
    final repositorio = CatalogoRepositoryFalso();
    when(
      () => repositorio.consultarServicios(forzar: any(named: 'forzar')),
    ).thenAnswer(
      (_) async => [
        const Servicio(
          idServicio: 1,
          nombre:
              'Compañía de servicios con un nombre muy largo que debe truncarse sin desbordar',
          idCategoria: 1,
          productos: [
            Producto(
              idProducto: 1,
              producto: 'Recarga',
              idServicio: 1,
              servicio:
                  'Compañía de servicios con un nombre muy largo que debe truncarse sin desbordar',
              idCategoria: 1,
              precio: 50,
              tipoFront: TipoFront.recarga,
            ),
          ],
        ),
        const Servicio(
          idServicio: 2,
          nombre: 'Servicio de agua',
          idCategoria: 15,
          productos: [
            Producto(
              idProducto: 2,
              producto: 'Pago',
              idServicio: 2,
              servicio: 'Servicio de agua',
              idCategoria: 15,
              precio: 0,
              tipoFront: TipoFront.pagoServicio,
            ),
          ],
        ),
      ],
    );
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      Provider<CatalogoRepository>.value(
        value: repositorio,
        child: const MaterialApp(home: CatalogoPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('¿Qué necesitas pagar?'), findsNothing);
    expect(
      find.text('Elige el tipo de servicio y después selecciona la compañía.'),
      findsNothing,
    );
    expect(
      tester.getTopLeft(find.byType(SearchBar)).dy,
      lessThan(tester.getTopLeft(find.text('1. Tipo de servicio')).dy),
    );
    expect(find.text('2. Compañía'), findsOneWidget);
    expect(
      find.text(
        'Compañía de servicios con un nombre muy largo que debe truncarse sin desbordar',
      ),
      findsNWidgets(2),
    );
    expect(find.byKey(const ValueKey('servicio-1')), findsOneWidget);
    expect(find.byType(SliverGrid), findsNothing);
    expect(
      tester.widget<LogoServicio>(find.byType(LogoServicio).first).tamano,
      44,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Agua'));
    await tester.pumpAndSettle();

    final filtroAgua = find.widgetWithText(FilterChip, 'Servicio de agua');
    expect(filtroAgua, findsOneWidget);
    expect(find.text('Servicio de agua'), findsNWidgets(2));
    expect(
      find.text(
        'Compañía de servicios con un nombre muy largo que debe truncarse sin desbordar',
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(filtroAgua);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(filtroAgua).selected, isTrue);
    expect(find.text('Servicio de agua'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'el tipo de servicio define las compañías y ambos filtros limitan las tarjetas',
    (tester) async {
      Map<String, dynamic> json(
        int idServicio,
        String servicio,
        int categoria, {
        int tipoFront = 1,
      }) => {
        'idProducto': idServicio * 10,
        'producto': '$servicio plan',
        'idServicio': idServicio,
        'servicio': servicio,
        'idCatTipoServicio': categoria,
        'precio': 100,
        'tipoFront': tipoFront,
        'tipoReferencia': 'a',
      };
      final servicios = Servicio.agrupar(
        [
          json(133, 'Telcel', 2),
          json(3584, 'Telcel Datos', 2),
          json(734, 'Telcel Pospago', 2, tipoFront: 2),
          json(124, 'Movistar', 1),
          json(107, 'Telmex', 5, tipoFront: 2),
          json(1591, 'Bait Internet en Casa', 19),
          json(1487, 'Bait', 13),
        ].map(Producto.desdeJson),
      );
      final repositorio = CatalogoRepositoryFalso();
      when(
        () => repositorio.consultarServicios(forzar: any(named: 'forzar')),
      ).thenAnswer((_) async => servicios);
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        Provider<CatalogoRepository>.value(
          value: repositorio,
          child: const MaterialApp(home: CatalogoPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SliverGrid), findsOneWidget);
      expect(find.text('7 resultados'), findsOneWidget);
      expect(
        tester.widget<LogoServicio>(find.byType(LogoServicio).first).tamano,
        72,
      );
      expect(
        tester
            .widget<LogoServicio>(find.byType(LogoServicio).first)
            .rellenoInterior,
        0,
      );
      final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      expect(
        (grid.gridDelegate as SliverGridDelegateWithMaxCrossAxisExtent)
            .mainAxisExtent,
        264,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Ver opciones'),
        findsNWidgets(7),
      );

      Finder chip(String texto) => find.widgetWithText(FilterChip, texto);

      await tester.tap(chip('Telefonía móvil'));
      await tester.pumpAndSettle();
      expect(chip('Telcel'), findsOneWidget);
      expect(chip('Telcel Datos'), findsNothing);
      expect(chip('Bait'), findsOneWidget);
      expect(chip('Telmex'), findsNothing);
      expect(find.text('Telcel Datos'), findsOneWidget);
      expect(find.text('Telcel Pospago'), findsOneWidget);

      await tester.tap(chip('Telcel'));
      await tester.pumpAndSettle();
      expect(find.text('Telcel Datos'), findsOneWidget);
      expect(find.text('Telcel Pospago'), findsOneWidget);
      expect(find.text('Movistar'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('servicio-124')),
          matching: find.text('Movistar'),
        ),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('servicio-133')), findsOneWidget);
      expect(find.byKey(const ValueKey('servicio-3584')), findsOneWidget);
      expect(find.byKey(const ValueKey('servicio-734')), findsOneWidget);

      await tester.tap(chip('Internet y telefonía fija'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(chip('Todas')).selected, isTrue);
      expect(chip('Telcel'), findsNothing);
      expect(chip('Telmex'), findsOneWidget);
      expect(chip('Bait'), findsOneWidget);

      await tester.tap(chip('Bait'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('servicio-1591')), findsOneWidget);
      expect(find.byKey(const ValueKey('servicio-107')), findsNothing);
      expect(find.byKey(const ValueKey('servicio-1487')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
