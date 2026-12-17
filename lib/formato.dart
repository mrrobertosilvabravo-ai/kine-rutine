// Funciones para mostrar fechas y números en español de Chile.

const _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];
const _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

bool _mismoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 4 dic 2026
String fechaCorta(DateTime fecha) {
  final f = fecha.toLocal();
  return '${f.day} ${_meses[f.month - 1]} ${f.year}';
}

/// Hoy, Ayer o «vie 4 dic».
String fechaConDia(DateTime fecha) {
  final f = fecha.toLocal();
  final hoy = DateTime.now();
  if (_mismoDia(f, hoy)) return 'Hoy';
  if (_mismoDia(f, hoy.subtract(const Duration(days: 1)))) return 'Ayer';
  return '${_dias[f.weekday - 1]} ${f.day} ${_meses[f.month - 1]}';
}

/// 2026-12-04, para guardar fechas sin hora.
String fechaIso(DateTime f) =>
    '${f.year.toString().padLeft(4, '0')}-'
    '${f.month.toString().padLeft(2, '0')}-'
    '${f.day.toString().padLeft(2, '0')}';

/// 20 → «20», 17.5 → «17,5».
String numeroCorto(num n) {
  var texto = n.toStringAsFixed(2);
  texto = texto.replaceFirst(RegExp(r'0+$'), '');
  texto = texto.replaceFirst(RegExp(r'\.$'), '');
  return texto.replaceAll('.', ',');
}

/// 120 → «2 min», 90 → «1 min 30 s», 45 → «45 s».
String formatoDescanso(int segundos) {
  final minutos = segundos ~/ 60;
  final resto = segundos % 60;
  if (minutos == 0) return '$resto s';
  if (resto == 0) return '$minutos min';
  return '$minutos min $resto s';
}

/// Lee el descanso escrito en minutos («1,5» o «2») y lo pasa a segundos.
int? segundosDesdeMinutos(String texto) {
  final minutos = leerNumero(texto);
  return minutos == null ? null : (minutos * 60).round();
}

String formatoKg(num? kg) => kg == null ? '—' : '${numeroCorto(kg)} kg';

/// Lee «61,5» o «61.5», con o sin espacios y con o sin unidad al final
/// («7,5 kg», «1,5 min», «170 cm»). Devuelve null si está vacío o no es un
/// número.
double? leerNumero(String texto) {
  final limpio = texto
      .toLowerCase()
      .replaceAll(RegExp(r'\s'), '')
      .replaceFirst(RegExp(r'(kg|kilos?|min|minutos?|cm)$'), '')
      .replaceAll(',', '.');
  if (limpio.isEmpty) return null;
  return double.tryParse(limpio);
}

int? edadDesde(DateTime? nacimiento) {
  if (nacimiento == null) return null;
  final hoy = DateTime.now();
  var edad = hoy.year - nacimiento.year;
  final yaCumplio = hoy.month > nacimiento.month ||
      (hoy.month == nacimiento.month && hoy.day >= nacimiento.day);
  if (!yaCumplio) edad--;
  return edad;
}
