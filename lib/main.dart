import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'picker.dart';

const workerUrl = String.fromEnvironment('WORKER_URL');
const categories = ['chicken', 'mutton', 'beef', 'machli', 'sabzi', 'daal', 'chawal'];

const cream = Color(0xFFFFF4E4);
const masala = Color(0xFFD9541E);
const haldi = Color(0xFFF2A531);
const ink = Color(0xFF4A2511);

/// Icon + color for each category (null = Sab).
(IconData, Color) look(String? c) => switch (c) {
      'chicken' => (Icons.egg_alt, const Color(0xFFE8892B)),
      'mutton' => (Icons.kebab_dining, const Color(0xFFB5452A)),
      'beef' => (Icons.lunch_dining, const Color(0xFF8E3B2E)),
      'machli' => (Icons.set_meal, const Color(0xFF2E8B9A)),
      'sabzi' => (Icons.eco, const Color(0xFF4E9A3A)),
      'daal' => (Icons.soup_kitchen, const Color(0xFFD9A21B)),
      'chawal' => (Icons.rice_bowl, const Color(0xFFB08A5A)),
      _ => (Icons.restaurant, masala),
    };

String cap(String s) => s[0].toUpperCase() + s.substring(1);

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
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Poppins',
      colorScheme: ColorScheme.fromSeed(seedColor: masala, primary: masala, surface: cream, onSurface: ink),
      scaffoldBackgroundColor: cream,
      appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          foregroundColor: ink,
          centerTitle: true,
          titleTextStyle: TextStyle(fontFamily: 'Poppins', fontSize: 22, fontWeight: FontWeight.w700, color: ink)),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 56),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w600))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 56),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: ink,
              side: const BorderSide(color: ink, width: 1.5),
              textStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w600))),
      chipTheme: const ChipThemeData(
          shape: StadiumBorder(), side: BorderSide.none, labelStyle: TextStyle(fontWeight: FontWeight.w600)),
      dialogTheme: DialogThemeData(
          backgroundColor: cream, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
    ),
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
          icon: const Icon(Icons.menu_book_rounded),
          tooltip: 'Meri dishes',
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const DishesScreen()));
            setState(() {});
          },
        ),
      ]),
      body: SafeArea(
        child: Column(children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              for (final c in [null, ...categories])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(look(c).$1, size: 18, color: category == c ? Colors.white : look(c).$2),
                    label: Text(cap(c ?? 'sab')),
                    showCheckmark: false,
                    selected: category == c,
                    selectedColor: look(c).$2,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                        fontFamily: 'Poppins', fontWeight: FontWeight.w600, color: category == c ? Colors.white : ink),
                    onSelected: (_) => setState(() {
                      category = c;
                      current = null;
                      skipped.clear();
                    }),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 600),
                  switchInCurve: Curves.elasticOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, a) => ScaleTransition(
                    scale: a,
                    child: RotationTransition(turns: Tween(begin: -0.04, end: 0.0).animate(a), child: child),
                  ),
                  child: current != null
                      ? DishCard(current!, key: ValueKey(current!.name))
                      : Message(
                          key: ValueKey('$started${dishes.isEmpty}'),
                          icon: started ? Icons.celebration : Icons.soup_kitchen,
                          text: started
                              ? 'Aur koi dish nahi bachi is hafte'
                              : dishes.isEmpty
                                  ? 'Pehle apni dishes add karein\n(upar kitaab wala icon)'
                                  : 'Chalo dekhte hain aaj kya banega!'),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: current == null
                ? SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                        onPressed: dishes.isEmpty ? null : next,
                        icon: const Icon(Icons.casino_rounded),
                        label: const Text('Aaj kya banayein?')),
                  )
                : Row(children: [
                    Expanded(
                        child: OutlinedButton(onPressed: next, child: const Text('Kuch aur'))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: FilledButton(onPressed: accept, child: const Text('Yehi banayenge'))),
                  ]),
          ),
        ]),
      ),
    );
  }
}

class DishCard extends StatelessWidget {
  final Dish dish;
  const DishCard(this.dish, {super.key});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = look(dish.category);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, Color.lerp(color, ink, 0.45)!]),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 12))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Aaj banega', style: TextStyle(color: Colors.white70, fontSize: 16)),
        const SizedBox(height: 16),
        CircleAvatar(radius: 40, backgroundColor: Colors.white, child: Icon(icon, size: 44, color: color)),
        const SizedBox(height: 20),
        Text(dish.name,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700, height: 1.15)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
          child: Text(cap(dish.category), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

class Message extends StatelessWidget {
  final IconData icon;
  final String text;
  const Message({required this.icon, required this.text, super.key});

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(color: haldi.withValues(alpha: 0.25), shape: BoxShape.circle),
          child: Icon(icon, size: 72, color: masala),
        ),
        const SizedBox(height: 24),
        Text(text,
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: ink, fontWeight: FontWeight.w600)),
      ]);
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
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: name,
                    decoration: InputDecoration(
                      hintText: 'Dish ka naam',
                      filled: true,
                      fillColor: cream,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    onSubmitted: (_) => add(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                    icon: const Icon(Icons.add), onPressed: add, style: IconButton.styleFrom(minimumSize: const Size(52, 52))),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final c in categories)
                  ChoiceChip(
                    avatar: Icon(look(c).$1, size: 16, color: category == c ? Colors.white : look(c).$2),
                    label: Text(cap(c)),
                    showCheckmark: false,
                    selected: category == c,
                    selectedColor: look(c).$2,
                    backgroundColor: cream,
                    labelStyle: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, color: category == c ? Colors.white : ink),
                    onSelected: (_) => setState(() => category = c),
                  ),
              ]),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
              for (final d in dishes)
                Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor: look(d.category).$2.withValues(alpha: 0.15),
                        child: Icon(look(d.category).$1, color: look(d.category).$2)),
                    title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(cap(d.category)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: masala),
                      onPressed: () {
                        setState(() => dishes.remove(d));
                        save();
                      },
                    ),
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
              ? Center(child: Message(icon: Icons.cloud_off_rounded, text: '${s.error}'))
              : !s.hasData
                  ? const Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Recipe aa rahi hai...', style: TextStyle(color: ink)),
                    ]))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                        child: SelectableText(s.data!, style: const TextStyle(fontSize: 16, height: 1.6, color: ink)),
                      ),
                    ),
        ),
      );
}
