import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db_helper.dart';
import 'nota.dart';

final ValueNotifier<bool> modoOscuro = ValueNotifier(false);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  modoOscuro.value = prefs.getBool('modo_oscuro') ?? false;
  runApp(const MiApp());
}

class MiApp extends StatelessWidget {
  const MiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: modoOscuro,
      builder: (_, oscuro, __) => MaterialApp(
        title: 'Notas',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.teal),
        darkTheme: ThemeData(
            colorSchemeSeed: Colors.teal, brightness: Brightness.dark),
        themeMode: oscuro ? ThemeMode.dark : ThemeMode.light,
        home: const ListaNotas(),
      ),
    );
  }
}

class ListaNotas extends StatefulWidget {
  const ListaNotas({super.key});
  @override
  State<ListaNotas> createState() => _ListaNotasState();
}

class _ListaNotasState extends State<ListaNotas> {
  List<Nota> _notas = [];
  String _busqueda = '';
  bool _buscando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final n = await DbHelper.instance.listar(busqueda: _busqueda);
    if (mounted) setState(() => _notas = n);
  }

  Future<void> _abrirEditor([Nota? nota]) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => Editor(nota: nota)));
    _cargar();
  }

  Future<void> _borrar(Nota n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Borrar nota'),
        content: Text('¿Borrar "${n.titulo}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Borrar')),
        ],
      ),
    );
    if (ok == true) {
      await DbHelper.instance.borrar(n.id!);
      _cargar();
    }
  }

  Future<void> _cambiarModo(bool v) async {
    modoOscuro.value = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('modo_oscuro', v);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _buscando
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                    hintText: 'Buscar por título', border: InputBorder.none),
                onChanged: (v) {
                  _busqueda = v;
                  _cargar();
                },
              )
            : const Text('Mis notas'),
        actions: [
          IconButton(
            icon: Icon(_buscando ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _buscando = !_buscando;
                if (!_buscando) _busqueda = '';
              });
              _cargar();
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: modoOscuro,
            builder: (_, v, __) => Switch(value: v, onChanged: _cambiarModo),
          ),
        ],
      ),
      body: _notas.isEmpty
          ? Center(
              child: Text(_busqueda.isEmpty
                  ? 'No hay notas todavía.\nToca + para crear una.'
                  : 'Sin resultados.',
                  textAlign: TextAlign.center))
          : ListView.builder(
              itemCount: _notas.length,
              itemBuilder: (_, i) {
                final n = _notas[i];
                return ListTile(
                  leading: Icon(n.fijada ? Icons.push_pin : Icons.note),
                  title: Text(n.titulo),
                  subtitle: Text(
                      '${n.contenido}\n${n.fecha.day}/${n.fecha.month}/${n.fecha.year}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  isThreeLine: true,
                  onTap: () => _abrirEditor(n),
                  trailing: IconButton(
                      icon: const Icon(Icons.delete), onPressed: () => _borrar(n)),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
          onPressed: () => _abrirEditor(), child: const Icon(Icons.add)),
    );
  }
}

class Editor extends StatefulWidget {
  final Nota? nota;
  const Editor({super.key, this.nota});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final TextEditingController _titulo =
      TextEditingController(text: widget.nota?.titulo ?? '');
  late final TextEditingController _contenido =
      TextEditingController(text: widget.nota?.contenido ?? '');
  late bool _fijada = widget.nota?.fijada ?? false;

  Future<void> _guardar() async {
    if (_titulo.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('El título es obligatorio')));
      return;
    }
    final n = Nota(
      id: widget.nota?.id,
      titulo: _titulo.text.trim(),
      contenido: _contenido.text,
      fecha: DateTime.now(),
      fijada: _fijada,
    );
    if (widget.nota == null) {
      await DbHelper.instance.crear(n);
    } else {
      await DbHelper.instance.editar(n);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nota == null ? 'Nueva nota' : 'Editar nota'),
        actions: [IconButton(icon: const Icon(Icons.save), onPressed: _guardar)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
              controller: _titulo,
              decoration: const InputDecoration(labelText: 'Título')),
          const SizedBox(height: 12),
          Expanded(
            child: TextField(
              controller: _contenido,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: const InputDecoration(
                  labelText: 'Contenido', border: OutlineInputBorder()),
            ),
          ),
          SwitchListTile(
              title: const Text('Fijar nota'),
              value: _fijada,
              onChanged: (v) => setState(() => _fijada = v)),
        ]),
      ),
    );
  }
}
