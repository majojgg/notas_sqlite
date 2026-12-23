class Nota {
  final int? id;
  final String titulo;
  final String contenido;
  final DateTime fecha;
  final bool fijada;

  Nota({
    this.id,
    required this.titulo,
    required this.contenido,
    required this.fecha,
    this.fijada = false,
  });

  // DateTime -> int (milisegundos), bool -> 0/1
  Map<String, Object?> toMap() => {
        'id': id,
        'titulo': titulo,
        'contenido': contenido,
        'fecha': fecha.millisecondsSinceEpoch,
        'fijada': fijada ? 1 : 0,
      };

  // int -> DateTime, 0/1 -> bool
  factory Nota.fromMap(Map<String, Object?> m) => Nota(
        id: m['id'] as int?,
        titulo: m['titulo'] as String,
        contenido: m['contenido'] as String,
        fecha: DateTime.fromMillisecondsSinceEpoch(m['fecha'] as int),
        fijada: (m['fijada'] as int) == 1,
      );
}
