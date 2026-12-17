import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'picker.dart';

const workerUrl = String.fromEnvironment('WORKER_URL');
const categories = ['chicken', 'mutton', 'beef', 'machli', 'sabzi', 'daal', 'chawal'];

late SharedPreferences prefs;
List<Dish> dishes = [];

void save() => prefs.setString('dishes', jsonEncode(dishes));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString('dishes');
  if (raw != null) dishes = [for (final j in jsonDecode(raw)) Dish.fromJson(j)];
  runApp(MaterialApp(
    title: 'Aaj kya pakaun',
    theme: ThemeData(colorSchemeSeed: Colors.deepOrange),
    home: const PickScreen(),
  ));
}

class PickScreen extends StatefulWidget {
  const PickScreen({super.key});
  @override
  State<PickScreen> createState() => _PickScreenState();
}

class _PickScreenState extends State<PickScreen> {
  String? category;
  Dish? current;
  final skipped = <String>{};

  void next() => setState(() {
        if (current != null) skipped.add(current!.name);
        current = pick(dishes, DateTime.now(), category: category, skipped: skipped);
      });

  Future<void> accept() async {
    final d = current!;
    setState(() {
      d.lastCooked = DateTime.now();
      current = null;
      skipped.clear();
    });
    save();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${d.name} pakayenge!'),
        content: const Text('Recipe chahiye?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Nahi')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Haan')),
        ],
      ),
    );
    if (yes == true && mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeScreen(d.name)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final started = current != null || skipped.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Aaj kya pakaun?'), actions: [
        IconButton(
          icon: const Icon(Icons.list),
          tooltip: 'Meri dishes',
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const DishesScreen()));
            setState(() {});
          },
        ),
      ]),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Wrap(spacing: 8, children: [
            for (final c in [null, ...categories])
              ChoiceChip(
                label: Text(c ?? 'Sab'),
                selected: category == c,
                onSelected: (_) => setState(() {
                  category = c;
                  current = null;
                  skipped.clear();
                }),
              ),
          ]),
          const Spacer(),
          if (current != null)
            Text(current!.name, style: Theme.of(context).textTheme.displaySmall, textAlign: TextAlign.center)
          else if (started)
            const Text('Aur koi dish nahi bachi is hafte', textAlign: TextAlign.center)
          else if (dishes.isEmpty)
            const Text('Pehle apni dishes add karein (upar list icon)', textAlign: TextAlign.center),
          const Spacer(),
          if (current == null)
            FilledButton(onPressed: dishes.isEmpty ? null : next, child: const Text('Aaj kya banayein?'))
          else
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              OutlinedButton(onPressed: next, child: const Text('Kuch aur')),
              const SizedBox(width: 16),
              FilledButton(onPressed: accept, child: const Text('Yehi banayenge')),
            ]),
        ]),
      ),
    );
  }
}

class DishesScreen extends StatefulWidget {
  const DishesScreen({super.key});
  @override
  State<DishesScreen> createState() => _DishesScreenState();
}

class _DishesScreenState extends State<DishesScreen> {
  final name = TextEditingController();
  String category = categories.first;

  void add() {
    final n = name.text.trim();
    if (n.isEmpty || dishes.any((d) => d.name == n)) return;
    setState(() => dishes.add(Dish(n, category)));
    name.clear();
    save();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Meri dishes')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: name,
                  decoration: const InputDecoration(hintText: 'Dish ka naam'),
                  onSubmitted: (_) => add(),
                ),
              ),
              DropdownButton<String>(
                value: category,
                items: [for (final c in categories) DropdownMenuItem(value: c, child: Text(c))],
                onChanged: (c) => setState(() => category = c!),
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: add),
            ]),
          ),
          Expanded(
            child: ListView(children: [
              for (final d in dishes)
                ListTile(
                  title: Text(d.name),
                  subtitle: Text(d.category),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () {
                      setState(() => dishes.remove(d));
                      save();
                    },
                  ),
                ),
            ]),
          ),
        ]),
      );
}

class RecipeScreen extends StatelessWidget {
  final String dish;
  const RecipeScreen(this.dish, {super.key});

  Future<String> load() async {
    final key = 'recipe:$dish';
    final cached = prefs.getString(key);
    if (cached != null) return cached;
    final res = await http.post(Uri.parse(workerUrl),
        headers: {'content-type': 'application/json'}, body: jsonEncode({'dish': dish}));
    if (res.statusCode != 200) throw 'Recipe nahi mili (${res.statusCode})';
    final text = jsonDecode(res.body)['recipe'] as String;
    prefs.setString(key, text);
    return text;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(dish)),
        body: FutureBuilder<String>(
          future: load(),
          builder: (_, s) => s.hasError
              ? Center(child: Text('${s.error}'))
              : !s.hasData
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(padding: const EdgeInsets.all(16), child: SelectableText(s.data!)),
        ),
      );
}
