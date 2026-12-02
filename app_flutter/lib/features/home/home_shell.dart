import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';

/// Navegación principal: barra inferior en teléfonos y riel lateral en pantallas anchas.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navegacion});

  final StatefulNavigationShell navegacion;

  static const _destinos = [
    (Icons.payments_outlined, Icons.payments, 'Pago'),
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Historial'),
    (Icons.person_outline, Icons.person, 'Mi cuenta'),
  ];

  void _ir(int indice) => navegacion.goBranch(indice, initialLocation: indice == navegacion.currentIndex);

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    if (ancho < 840) {
      return Scaffold(
        body: navegacion,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navegacion.currentIndex,
          onDestinationSelected: _ir,
          destinations: [
            for (final (icono, seleccionado, texto) in _destinos)
              NavigationDestination(icon: Icon(icono), selectedIcon: Icon(seleccionado), label: texto),
          ],
        ),
      );
    }

    final sesion = context.watch<SessionController>().sesion;
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: ancho >= 1100,
            labelType: ancho >= 1100 ? null : NavigationRailLabelType.all,
            selectedIndex: navegacion.currentIndex,
            onDestinationSelected: _ir,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: ancho >= 1100
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'GestoPago',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    )
                  : CircleAvatar(
                      radius: 20,
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        semanticLabel: 'GestoPago',
                      ),
                    ),
            ),
            trailing: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: ancho >= 1100
                  ? SizedBox(
                      width: 224,
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(_inicial(sesion?.nombreCompleto)),
                        ),
                        title: Text(
                          sesion?.nombreCompleto ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: const Text('Cuenta'),
                      ),
                    )
                  : CircleAvatar(
                      radius: 18,
                      child: Text(_inicial(sesion?.nombreCompleto)),
                    ),
              ),
            destinations: [
              for (final (icono, seleccionado, texto) in _destinos)
                NavigationRailDestination(
                  icon: Icon(icono),
                  selectedIcon: Icon(seleccionado),
                  label: Text(texto),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navegacion),
        ],
      ),
    );
  }

  static String _inicial(String? nombre) =>
      (nombre == null || nombre.isEmpty) ? '?' : nombre.trim()[0].toUpperCase();
}
