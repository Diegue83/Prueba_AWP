import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/validadores.dart';
import '../../data/models/catalogos_registro.dart';
import '../../data/models/codigo_postal.dart';
import '../../data/models/cuenta.dart';
import '../../data/models/identificacion_mexicana.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/catalogo_postal_repository.dart';
import '../../shared/widgets/estados.dart';

/// Alta de cliente (`POST /clientes`). Con el correo y la contraseña de aquí se entra
/// tanto en la app móvil como en la web.
class RegistroPage extends StatefulWidget {
  const RegistroPage({super.key});

  @override
  State<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends State<RegistroPage> {
  static const _pasos = [
    'Datos personales',
    'Domicilio',
    'Identificación',
    'Contacto',
    'Actividad económica',
    'Acceso',
  ];

  /// Paso en el que está cada campo que valida el backend, para llevar al usuario al error.
  static const _pasoDelCampo = {
    'nombre': 0,
    'segundoNombre': 0,
    'apellidoPaterno': 0,
    'apellidoMaterno': 0,
    'fechaNacimiento': 0,
    'sexo': 0,
    'estadoCivil': 0,
    'nacionalidad': 0,
    'curp': 2,
    'rfc': 2,
    'correo': 3,
    'telefonoMovil': 3,
    'telefonoAlterno': 3,
    'domicilio': 1,
    'ocupacion': 4,
    'empresa': 4,
    'ingresoMensual': 4,
    'contrasena': 5,
  };

  final _formularios = List.generate(
    _pasos.length,
    (_) => GlobalKey<FormState>(),
  );
  final _pasosIntentados = List<bool>.filled(_pasos.length, false);
  final _c = <String, TextEditingController>{};
  int _paso = 0;
  int _pasoMaximo = 0;
  DateTime? _fechaNacimiento;
  String? _sexo;
  String? _estadoCivil;
  String? _nacionalidad;
  String? _ocupacion;
  String? _empresa;
  CodigoPostal? _datosPostales;
  String? _coloniaSeleccionada;
  String? _errorCodigoPostal;
  int _consultaPostal = 0;
  bool _consultandoCodigoPostal = false;
  String? _errorIdentificacion;
  late final Future<List<Nacionalidad>> _nacionalidades = context
      .read<AuthRepository>()
      .consultarNacionalidades();
  bool _enviando = false;
  bool _ocultar = true;
  ApiException? _error;

  bool get _empresaNoAplica =>
      _ocupacion == 'Estudiante' || _ocupacion == 'Desempleado';

  static const _sexos = {
    'MUJER': 'Mujer',
    'HOMBRE': 'Hombre',
    'NO_BINARIO': 'No binario',
  };
  static const _estadosCiviles = {
    'SOLTERO': 'Soltero(a)',
    'CASADO': 'Casado(a)',
    'DIVORCIADO': 'Divorciado(a)',
    'VIUDO': 'Viudo(a)',
    'UNION_LIBRE': 'Unión libre',
  };
  static final _ocupaciones = {
    for (final valor in CatalogosRegistro.ocupaciones) valor: valor,
  };
  static final _empresas = {
    for (final valor in CatalogosRegistro.empresas) valor: valor,
  };

  TextEditingController _campo(String nombre) =>
      _c.putIfAbsent(nombre, TextEditingController.new);

  String? _texto(String nombre) {
    final valor = _c[nombre]?.text.trim() ?? '';
    return valor.isEmpty ? null : valor;
  }

  @override
  void dispose() {
    for (final controlador in _c.values) {
      controlador.dispose();
    }
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(hoy.year - 25),
      firstDate: DateTime(hoy.year - 100),
      lastDate: DateTime(hoy.year - 18, hoy.month, hoy.day),
      helpText: 'Fecha de nacimiento',
    );
    if (elegida != null) {
      setState(() => _fechaNacimiento = elegida);
    }
  }

  Future<void> _consultarCodigoPostal(String valor) async {
    final codigo = valor.trim();
    final consulta = ++_consultaPostal;
    setState(() {
      _datosPostales = null;
      _coloniaSeleccionada = null;
      _errorCodigoPostal = null;
      _consultandoCodigoPostal = codigo.length == 5;
      _campo('municipio').clear();
      _campo('estado').clear();
      _campo('pais').clear();
      _campo('colonia').clear();
    });
    if (codigo.length != 5) {
      return;
    }

    try {
      final datos = await context.read<CatalogoPostalRepository>().consultar(
        codigo,
      );
      if (!mounted || consulta != _consultaPostal) {
        return;
      }
      setState(() {
        _datosPostales = datos;
        _campo('municipio').text = datos.municipio;
        _campo('estado').text = datos.estado;
        _campo('pais').text = datos.pais;
        if (datos.colonias.length == 1) {
          _coloniaSeleccionada = datos.colonias.single;
          _campo('colonia').text = datos.colonias.single;
        }
      });
    } on ApiException catch (e) {
      if (mounted && consulta == _consultaPostal) {
        setState(() => _errorCodigoPostal = e.mensajeCompleto);
      }
    } finally {
      if (mounted && consulta == _consultaPostal) {
        setState(() => _consultandoCodigoPostal = false);
      }
    }
  }

  String? _validarCodigoPostal(String? valor) {
    final errorFormato = Validadores.codigoPostal(valor);
    if (errorFormato != null) {
      return errorFormato;
    }
    if (_datosPostales == null) {
      return _consultandoCodigoPostal
          ? 'Espera a que termine la búsqueda del código postal'
          : 'No se pudo determinar la ubicación con este código postal';
    }
    return null;
  }

  void _sugerirIdentificacion() {
    final curp = IdentificacionMexicana.curpPrefijo(
      nombre: _texto('nombre') ?? '',
      segundoNombre: _texto('segundoNombre'),
      apellidoPaterno: _texto('apellidoPaterno') ?? '',
      apellidoMaterno: _texto('apellidoMaterno') ?? '',
      fechaNacimiento: _fechaNacimiento,
      sexo: _sexo,
      estado: _texto('estado'),
    );
    final rfc = IdentificacionMexicana.rfcPrefijo(
      nombre: _texto('nombre') ?? '',
      segundoNombre: _texto('segundoNombre'),
      apellidoPaterno: _texto('apellidoPaterno') ?? '',
      apellidoMaterno: _texto('apellidoMaterno') ?? '',
      fechaNacimiento: _fechaNacimiento,
    );
    if (curp == null || rfc == null) {
      setState(
        () => _errorIdentificacion =
            'Completa nombre, apellidos, fecha de nacimiento, sexo y domicilio para generar las sugerencias.',
      );
      return;
    }
    setState(() {
      _errorIdentificacion = null;
      _campo('curp').value = TextEditingValue(
        text: curp,
        selection: TextSelection.collapsed(offset: curp.length),
      );
      _campo('rfc').value = TextEditingValue(
        text: rfc,
        selection: TextSelection.collapsed(offset: rfc.length),
      );
    });
  }

  bool _validarPaso(int paso) {
    final valido = _formularios[paso].currentState?.validate() ?? true;
    if (!valido && !_pasosIntentados[paso]) {
      setState(() => _pasosIntentados[paso] = true);
    }
    return valido;
  }

  void _continuar() {
    if (!_validarPaso(_paso)) {
      return;
    }
    if (_paso == _pasos.length - 1) {
      _registrar();
      return;
    }
    setState(() {
      _error = null;
      _paso++;
      if (_paso > _pasoMaximo) {
        _pasoMaximo = _paso;
      }
    });
  }

  void _irAlPaso(int destino) {
    if (destino == _paso || destino > _pasoMaximo) {
      return;
    }
    if (destino > _paso && !_validarPaso(_paso)) {
      return;
    }
    setState(() => _paso = destino);
  }

  /// Lleva al primer paso que tenga un campo señalado por el backend (por ejemplo "curp: ya registrada").
  void _irAlPasoConError(ApiException error) {
    final pasos = [
      for (final detalle in error.detalles)
        _pasoDelCampo[detalle.split(':').first.split('.').first.trim()],
    ].whereType<int>();
    if (pasos.isNotEmpty) {
      _paso = pasos.reduce((a, b) => a < b ? a : b);
    }
  }

  StepState _estado(int paso) {
    if (paso == _paso) {
      return StepState.editing;
    }
    return paso < _pasoMaximo || (paso == _pasoMaximo && paso < _paso)
        ? StepState.complete
        : StepState.indexed;
  }

  Future<void> _registrar() async {
    setState(() => _error = null);
    final cliente = <String, dynamic>{
      'nombre': _texto('nombre'),
      'segundoNombre': _texto('segundoNombre'),
      'apellidoPaterno': _texto('apellidoPaterno'),
      'apellidoMaterno': _texto('apellidoMaterno'),
      'fechaNacimiento': DateFormat('yyyy-MM-dd').format(_fechaNacimiento!),
      'sexo': _sexo,
      'nacionalidad': _nacionalidad,
      'estadoCivil': _estadoCivil,
      'curp': _texto('curp')?.toUpperCase(),
      'rfc': _texto('rfc')?.toUpperCase(),
      'correo': _texto('correo')?.toLowerCase(),
      'telefonoMovil': _texto('telefonoMovil'),
      'telefonoAlterno': _texto('telefonoAlterno'),
      'ocupacion': _ocupacion,
      'empresa': _empresaNoAplica ? null : _empresa,
      'ingresoMensual': double.tryParse(_texto('ingresoMensual') ?? ''),
      'contrasena': _c['contrasena']!.text,
      'domicilio': {
        'calle': _texto('calle'),
        'numeroExterior': _texto('numeroExterior'),
        'numeroInterior': _texto('numeroInterior'),
        'colonia': _texto('colonia'),
        'municipio': _texto('municipio'),
        'estado': _texto('estado'),
        'codigoPostal': _texto('codigoPostal'),
        'pais': _texto('pais') ?? 'México',
      }..removeWhere((_, v) => v == null),
    }..removeWhere((_, v) => v == null);

    setState(() => _enviando = true);
    try {
      final cuenta = await context.read<AuthRepository>().registrarCliente(
        cliente,
      );
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.check_circle, size: 40),
          title: const Text('¡Registro exitoso!'),
          content: Text(
            'Tu cuenta${cuenta == null ? '' : ' $cuenta'} está lista. Inicia sesión con tu correo y contraseña; '
            'son los mismos en la app y en la web.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Iniciar sesión'),
            ),
          ],
        ),
      );
      if (mounted) {
        context.go(Rutas.login);
      }
    } on ApiException catch (e) {
      setState(() {
        _error = e;
        _irAlPasoConError(e);
      });
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final esEscritorio = ancho >= 900;
    final dosColumnas = ancho >= 700;
    final secciones = _secciones();
    final paso = Stepper(
      type: StepperType.horizontal,
      currentStep: _paso,
      onStepContinue: _enviando ? null : _continuar,
      onStepCancel: _enviando || _paso == 0
          ? null
          : () => setState(() => _paso--),
      onStepTapped: _enviando ? null : _irAlPaso,
      controlsBuilder: _controles,
      steps: [
        for (var i = 0; i < _pasos.length; i++)
          Step(
            title: const Text(''),
            isActive: i <= _pasoMaximo,
            state: _estado(i),
            content: Form(
              autovalidateMode: _pasosIntentados[i]
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              key: _formularios[i],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _pasos[i],
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  _Campos(dosColumnas: dosColumnas, campos: secciones[i]),
                ],
              ),
            ),
          ),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: ContenidoCentrado(
        anchoMaximo: esEscritorio ? 1120 : 960,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: esEscritorio ? 28 : 0,
            vertical: esEscritorio ? 24 : 0,
          ),
          child: esEscritorio
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: paso,
                  ),
                )
              : paso,
        ),
      ),
    );
  }

  List<List<Widget>> _secciones() => [
    [
      _campoTexto(
        'nombre',
        'Nombre',
        validador: (v) =>
            Validadores.soloLetras(v, campo: 'El nombre', minimo: 3),
      ),
      _campoTexto(
        'segundoNombre',
        'Segundo nombre (opcional)',
        validador: (v) => Validadores.soloLetras(
          v,
          campo: 'El segundo nombre',
          obligatorio: false,
        ),
      ),
      _campoTexto(
        'apellidoPaterno',
        'Apellido paterno',
        validador: (v) =>
            Validadores.soloLetras(v, campo: 'El apellido paterno'),
      ),
      _campoTexto(
        'apellidoMaterno',
        'Apellido materno',
        validador: (v) =>
            Validadores.soloLetras(v, campo: 'El apellido materno'),
      ),
      _selectorFecha(),
      _desplegable('Sexo', _sexo, _sexos, (v) => setState(() => _sexo = v)),
      _desplegable(
        'Estado civil',
        _estadoCivil,
        _estadosCiviles,
        (v) => setState(() => _estadoCivil = v),
      ),
      _selectorNacionalidad(),
    ],
    [
      _campoTexto(
        'calle',
        'Calle',
        validador: (v) => Validadores.obligatorio(v, 'La calle'),
      ),
      _campoTexto(
        'numeroExterior',
        'Número exterior',
        validador: (v) => Validadores.obligatorio(v, 'El número exterior'),
      ),
      _campoTexto('numeroInterior', 'Número interior (opcional)'),
      _campoTexto(
        'codigoPostal',
        'Código postal',
        teclado: TextInputType.number,
        soloDigitos: true,
        longitud: 5,
        validador: _validarCodigoPostal,
        onChanged: _consultarCodigoPostal,
        ayuda: _consultandoCodigoPostal
            ? 'Buscando código postal…'
            : 'Al completar los 5 dígitos buscaremos tu colonia y municipio',
        sufijo: _consultandoCodigoPostal
            ? const Padding(
                padding: EdgeInsets.all(14),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : null,
      ),
      if (_errorCodigoPostal != null)
        _MensajeFormulario(mensaje: _errorCodigoPostal!, esError: true),
      if (_datosPostales == null || _datosPostales!.colonias.isEmpty)
        _campoTexto(
          'colonia',
          'Colonia',
          validador: (v) => Validadores.obligatorio(v, 'La colonia'),
        )
      else
        _desplegableColonias(_datosPostales!.colonias),
      if (_datosPostales != null) ...[
        _campoTexto('municipio', 'Municipio', soloLectura: true),
        _campoTexto('estado', 'Estado', soloLectura: true),
        _campoTexto(
          'pais',
          'País',
          validador: (v) => Validadores.obligatorio(v, 'El país'),
          soloLectura: true,
        ),
      ],
    ],
    [
      OutlinedButton.icon(
        onPressed: _sugerirIdentificacion,
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Sugerir primeros caracteres'),
      ),
      if (_errorIdentificacion != null)
        _MensajeFormulario(mensaje: _errorIdentificacion!, esError: true),
      _MensajeFormulario(
        mensaje:
            'Son sugerencias de captura, no una CURP/RFC oficial. Verifica los datos en tu documento y completa los caracteres faltantes.',
      ),
      _campoTexto(
        'curp',
        'CURP',
        mayusculas: true,
        validador: Validadores.curp,
        longitud: 18,
      ),
      _campoTexto(
        'rfc',
        'RFC con homoclave',
        mayusculas: true,
        validador: Validadores.rfc,
        longitud: 13,
      ),
    ],
    [
      _campoTexto(
        'correo',
        'Correo electrónico',
        teclado: TextInputType.emailAddress,
        validador: Validadores.correo,
      ),
      _campoTexto(
        'telefonoMovil',
        'Teléfono móvil',
        teclado: TextInputType.phone,
        soloDigitos: true,
        longitud: 10,
        validador: Validadores.telefono,
      ),
      _campoTexto(
        'telefonoAlterno',
        'Teléfono alterno (opcional)',
        teclado: TextInputType.phone,
        soloDigitos: true,
        longitud: 10,
        validador: (v) => Validadores.telefono(v, obligatorio: false),
      ),
    ],
    [
      _desplegable(
        'Ocupación',
        _ocupacion,
        _ocupaciones,
        (v) => setState(() {
          _ocupacion = v;
          if (_empresaNoAplica) {
            _empresa = null;
          }
        }),
      ),
      _desplegable(
        'Empresa',
        _empresa,
        _empresas,
        (v) => setState(() => _empresa = v),
        habilitado: !_empresaNoAplica,
      ),
      _campoTexto(
        'ingresoMensual',
        'Ingreso mensual',
        teclado: const TextInputType.numberWithOptions(decimal: true),
        prefijo: r'$ ',
        validador: (v) =>
            Validadores.monto(v, minimo: 0.01, maximo: 9999999999),
      ),
    ],
    [
      _campoContrasena('contrasena', 'Contraseña', Validadores.contrasenaNueva),
      _campoContrasena(
        'confirmacion',
        'Confirma tu contraseña',
        (v) =>
            v == _c['contrasena']?.text ? null : 'Las contraseñas no coinciden',
      ),
    ],
  ];

  Widget _controles(BuildContext context, ControlsDetails detalles) {
    final ultimo = detalles.stepIndex == _pasos.length - 1;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null && detalles.stepIndex == _paso) ...[
            _MensajeFormulario(
              titulo: 'No se pudo completar el registro',
              mensaje: _error!.mensajeCompleto,
              esError: true,
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: detalles.stepIndex > 0
                      ? TextButton.icon(
                          onPressed: detalles.onStepCancel,
                          icon: const Icon(Icons.arrow_back, size: 18),
                          label: const Text('Atrás'),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'Paso ${detalles.stepIndex + 1} de ${_pasos.length}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              BotonConCarga(
                texto: ultimo ? 'Crear mi cuenta' : 'Continuar',
                icono: ultimo ? Icons.check : Icons.arrow_forward,
                cargando: _enviando,
                alPresionar: detalles.onStepContinue,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _campoTexto(
    String nombre,
    String etiqueta, {
    String? Function(String?)? validador,
    TextInputType? teclado,
    bool mayusculas = false,
    bool soloDigitos = false,
    int? longitud,
    String? prefijo,
    String? inicial,
    String? ayuda,
    Widget? sufijo,
    bool soloLectura = false,
    ValueChanged<String>? onChanged,
  }) {
    final controlador = _campo(nombre);
    if (inicial != null && controlador.text.isEmpty) {
      controlador.text = inicial;
    }
    return TextFormField(
      controller: controlador,
      readOnly: soloLectura,
      decoration: InputDecoration(
        labelText: etiqueta,
        prefixText: prefijo,
        counterText: '',
        helperText: ayuda,
        suffixIcon: sufijo,
      ),
      keyboardType: teclado,
      textCapitalization: mayusculas
          ? TextCapitalization.characters
          : TextCapitalization.words,
      maxLength: longitud,
      inputFormatters: [
        if (soloDigitos) FilteringTextInputFormatter.digitsOnly,
      ],
      textInputAction: TextInputAction.next,
      validator: validador,
      onChanged: (valor) {
        if (_error != null) {
          setState(() => _error = null);
        }
        onChanged?.call(valor);
      },
    );
  }

  Widget _campoContrasena(
    String nombre,
    String etiqueta,
    String? Function(String?) validador,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _campo(nombre),
          obscureText: _ocultar,
          decoration: InputDecoration(
            labelText: etiqueta,
            helperText: nombre == 'contrasena'
                ? '8+ caracteres, mayúscula, minúscula y número'
                : null,
            suffixIcon: IconButton(
              tooltip: _ocultar ? 'Mostrar' : 'Ocultar',
              icon: Icon(_ocultar ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _ocultar = !_ocultar),
            ),
          ),
          autofillHints: const [AutofillHints.newPassword],
          validator: validador,
          onChanged: nombre == 'contrasena'
              ? (_) {
                  if (_error != null) {
                    setState(() => _error = null);
                  } else {
                    setState(() {});
                  }
                }
              : null,
        ),
        if (nombre == 'contrasena') ...[
          const SizedBox(height: 8),
          _IndicadorSeguridadContrasena(contrasena: _campo('contrasena').text),
        ],
      ],
    );
  }

  Widget _selectorFecha() {
    final texto = _fechaNacimiento == null
        ? ''
        : DateFormat('d MMMM yyyy', 'es_MX').format(_fechaNacimiento!);
    return FormField<DateTime>(
      validator: (_) =>
          _fechaNacimiento == null ? 'Indica tu fecha de nacimiento' : null,
      builder: (campo) => InkWell(
        onTap: () async {
          await _elegirFecha();
          campo.didChange(_fechaNacimiento);
        },
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Fecha de nacimiento',
            suffixIcon: const Icon(Icons.calendar_today),
            errorText: campo.errorText,
          ),
          isEmpty: _fechaNacimiento == null,
          child: Text(texto),
        ),
      ),
    );
  }

  Widget _desplegable(
    String etiqueta,
    String? valor,
    Map<String, String> opciones,
    ValueChanged<String?> alCambiar, {
    bool habilitado = true,
  }) {
    return DropdownButtonFormField<String>(
      key: etiqueta == 'Empresa' ? ValueKey('$valor-$habilitado') : null,
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: etiqueta,
        helperText: habilitado ? null : 'No aplica para esta ocupación',
      ),
      items: [
        for (final e in opciones.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: habilitado
          ? (seleccion) {
              if (_error != null) {
                setState(() => _error = null);
              }
              alCambiar(seleccion);
            }
          : null,
      validator: (v) =>
          !habilitado || v != null ? null : 'Selecciona una opción',
    );
  }

  Widget _desplegableColonias(List<String> colonias) {
    final seleccionada = _coloniaSeleccionada;
    return DropdownButtonFormField<String>(
      key: ValueKey('${_campo('codigoPostal').text}-$seleccionada'),
      initialValue: colonias.contains(seleccionada) ? seleccionada : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Colonia'),
      items: [
        for (final colonia in colonias)
          DropdownMenuItem(value: colonia, child: Text(colonia)),
      ],
      onChanged: (valor) => setState(() {
        _coloniaSeleccionada = valor;
        _campo('colonia').text = valor ?? '';
        _error = null;
      }),
      validator: (valor) =>
          valor == null ? 'Selecciona una colonia para tu código postal' : null,
    );
  }

  Widget _selectorNacionalidad() {
    return FutureBuilder<List<Nacionalidad>>(
      future: _nacionalidades,
      builder: (context, foto) {
        final lista = foto.data ?? const <Nacionalidad>[];
        return DropdownButtonFormField<String>(
          initialValue: _nacionalidad,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Nacionalidad',
            helperText: foto.hasError
                ? 'No se pudo cargar el catálogo de nacionalidades'
                : null,
          ),
          items: [
            for (final n in lista)
              DropdownMenuItem(value: n.nombre, child: Text(n.nombre)),
          ],
          onChanged: (v) => setState(() => _nacionalidad = v),
          validator: (v) => v == null ? 'Selecciona tu nacionalidad' : null,
        );
      },
    );
  }
}

class _Campos extends StatelessWidget {
  const _Campos({required this.campos, required this.dosColumnas});

  final List<Widget> campos;
  final bool dosColumnas;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: LayoutBuilder(
        builder: (context, restricciones) {
          final ancho = dosColumnas
              ? (restricciones.maxWidth - 16) / 2
              : restricciones.maxWidth;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final campo in campos) SizedBox(width: ancho, child: campo),
            ],
          );
        },
      ),
    );
  }
}

class _IndicadorSeguridadContrasena extends StatelessWidget {
  const _IndicadorSeguridadContrasena({required this.contrasena});

  final String contrasena;

  @override
  Widget build(BuildContext context) {
    final reglas = <(String, bool)>[
      (
        'Entre 8 y 72 caracteres',
        contrasena.length >= 8 && contrasena.length <= 72,
      ),
      ('Una mayúscula', RegExp(r'[A-Z]').hasMatch(contrasena)),
      ('Una minúscula', RegExp(r'[a-z]').hasMatch(contrasena)),
      ('Un número', RegExp(r'\d').hasMatch(contrasena)),
      (
        'Sin espacios',
        contrasena.isNotEmpty && !RegExp(r'\s').hasMatch(contrasena),
      ),
    ];
    final simbolo = RegExp(r'[^A-Za-z0-9\s]').hasMatch(contrasena);
    final puntos = reglas.where((regla) => regla.$2).length + (simbolo ? 1 : 0);
    final fuerte = puntos >= 5;
    final media = puntos >= 3;
    final color = fuerte
        ? Colors.green
        : media
        ? Colors.orange
        : Theme.of(context).colorScheme.error;
    final etiqueta = fuerte
        ? 'Fuerte'
        : media
        ? 'Media'
        : 'Débil';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Seguridad: $etiqueta',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              'Un símbolo la fortalece',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: puntos / 6,
          color: color,
          backgroundColor: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final regla in reglas)
              _ReglaContrasena(etiqueta: regla.$1, cumplida: regla.$2),
          ],
        ),
      ],
    );
  }
}

class _ReglaContrasena extends StatelessWidget {
  const _ReglaContrasena({required this.etiqueta, required this.cumplida});

  final String etiqueta;
  final bool cumplida;

  @override
  Widget build(BuildContext context) {
    final color = cumplida
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          cumplida ? Icons.check_circle : Icons.circle_outlined,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          etiqueta,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _MensajeFormulario extends StatelessWidget {
  const _MensajeFormulario({
    required this.mensaje,
    this.titulo,
    this.esError = false,
  });

  final String mensaje;
  final String? titulo;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final fondo = esError ? colores.errorContainer : colores.primaryContainer;
    final texto = esError
        ? colores.onErrorContainer
        : colores.onPrimaryContainer;
    return Semantics(
      liveRegion: esError,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              esError ? Icons.error_outline : Icons.info_outline,
              color: texto,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (titulo != null) ...[
                    Text(
                      titulo!,
                      style: TextStyle(
                        color: texto,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(mensaje, style: TextStyle(color: texto)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
