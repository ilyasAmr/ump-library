part of 'main.dart';

const ink = Color(0xff201b35),
    gold = Color(0xffffd794),
    lavender = Color(0xffcbb7f6);
ThemeData palette(bool light) {
  final colors =
      ColorScheme.fromSeed(
        seedColor: lavender,
        brightness: light ? Brightness.light : Brightness.dark,
      ).copyWith(
        surface: light ? const Color(0xfffaf6ef) : const Color(0xff171522),
        primary: light ? const Color(0xff634793) : lavender,
      );
  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(40, 50)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerHigh,
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainerLow,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 11, color: colors.onSurface),
      ),
    ),
  );
}

Color accent(BuildContext c) => Theme.of(c).colorScheme.primary;
Widget gap(double n) => SizedBox(height: n, width: n);
InputDecoration field(String s) => InputDecoration(labelText: s);
void notice(BuildContext c, String s) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(s)));
Future<void> go(BuildContext c, Widget w) =>
    Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => w));
Widget heading(String s, [double size = 23]) => Text(
  s,
  style: TextStyle(
    fontFamily: 'serif',
    fontWeight: FontWeight.w600,
    fontSize: size,
    height: 1.22,
  ),
);
Widget flow(List<Widget> children) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 760),
    child: ListView(
      padding: const EdgeInsets.fromLTRB(19, 18, 19, 40),
      children: children,
    ),
  ),
);
Widget page(String title, List<Widget> list) => Scaffold(
  appBar: AppBar(title: Text(title)),
  body: SafeArea(child: flow(list)),
);
Widget section(String s) => Padding(
  padding: const EdgeInsets.only(top: 23, bottom: 12),
  child: heading(s, 21),
);
Widget choices(
  Iterable<String> values,
  List selected,
  ValueChanged<String> tap,
) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 9),
  child: Wrap(
    spacing: 7,
    children: [
      for (final s in values.toSet())
        FilterChip(
          label: Text(s),
          selected: selected.contains(s),
          onSelected: (_) => tap(s),
        ),
    ],
  ),
);
Widget tile(IconData icon, String title, String sub, VoidCallback tap) => Card(
  margin: const EdgeInsets.only(bottom: 10),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    leading: Icon(icon),
    title: Text(title),
    subtitle: sub.isEmpty ? null : Text(sub),
    trailing: const Icon(Icons.chevron_right),
    onTap: tap,
  ),
);
Future<String?> ask(BuildContext c, String title, [String value = '']) async =>
    showDialog<String>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: value,
          autofocus: true,
          maxLines: 4,
          minLines: 1,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(d, value.trim());
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );

class Sky extends CustomPainter {
  final int seed;
  Sky(this.seed);
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height, r = Random(seed);
    final hue = [
      267,
      203,
      338,
      226,
      165,
      15,
      282,
      186,
      354,
      214,
    ][seed % 10].toDouble();
    Color tone(double l) => HSLColor.fromAHSL(1, hue, .38, l).toColor();
    final rect = Offset.zero & size;
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [tone(.14), tone(.34), tone(.72)],
      ).createShader(rect);
    c.drawRect(rect, p);
    p.shader = null;
    p.color = gold;
    for (int i = 0; i < 68; i++) {
      c.drawCircle(
        Offset(w * r.nextDouble(), h * r.nextDouble()),
        r.nextDouble() * 1.15,
        p,
      );
    }
    final x = w * (seed == 100 ? .79 : .28 + r.nextDouble() * .44);
    if (seed >= 10 && seed != 100) {
      c.save();
      c.translate(w * .5, h * .60);
      p.style = PaintingStyle.stroke;
      p.strokeWidth = w * .009;
      for (int i = 0; i < 3; i++) {
        c.rotate(pi / 3);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: w * .55, height: w * .19),
          p,
        );
      }
      p.style = PaintingStyle.fill;
      c.drawCircle(Offset.zero, w * .04, p);
      c.restore();
    } else {
      c.drawCircle(Offset(x, h * .61), h * .155, p);
      if (seed.isOdd) {
        p.color = tone(.32);
        c.drawCircle(Offset(x + h * .054, h * .57), h * .128, p);
      }
    }
    for (int j = 0; j < 3; j++) {
      final path = Path()..moveTo(0, h);
      for (int i = 0; i <= 48; i++) {
        final y =
            h *
            (.72 +
                j * .09 +
                .075 * sin(i * .15 + seed + j) +
                r.nextDouble() * .04);
        path.lineTo(w * i / 48, y);
        if (j == 1 && i % 3 == 0) {
          final xx = w * i / 48;
          path.lineTo(xx + h * .035, y - h * (.04 + r.nextDouble() * .14));
          path.lineTo(xx + h * .07, y + h * .04);
        }
      }
      path.lineTo(w, h);
      p.color = tone(.32 - j * .098);
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(Sky old) => seed != old.seed;
}

class Night extends StatelessWidget {
  final String title, subtitle;
  final double height;
  const Night({
    super.key,
    required this.title,
    required this.subtitle,
    this.height = 158,
  });
  @override
  Widget build(BuildContext c) => ClipRRect(
    borderRadius: BorderRadius.circular(23),
    child: CustomPaint(
      painter: Sky(100),
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.all(20),
        alignment: Alignment.topLeft,
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'Roboto',
            color: Colors.white,
            height: 1.4,
          ),
          child: FractionallySizedBox(
            widthFactor: .76,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_stories_rounded, color: gold),
                gap(10),
                heading(title, 25),
                gap(6),
                Text(subtitle),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget cover(Book b, [double w = 122]) => ClipRRect(
  borderRadius: BorderRadius.circular(w * .08),
  child: CustomPaint(
    painter: Sky(b.id),
    child: SizedBox(
      width: w,
      height: w * 1.48,
      child: Padding(
        padding: EdgeInsets.all(w * .08),
        child: Column(
          children: [
            Text(
              b.author.toUpperCase(),
              style: TextStyle(
                color: gold,
                fontSize: w * .061,
                letterSpacing: w * .01,
              ),
            ),
            gap(w * .06),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: w * .84,
                  child: Text(
                    b.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: w * .15,
                      color: Colors.white,
                      height: 1.04,
                    ),
                  ),
                ),
              ),
            ),
            gap(w * .78),
          ],
        ),
      ),
    ),
  ),
);
Widget fav(Book b) => ListenableBuilder(
  listenable: db,
  builder: (c, _) => IconButton(
    tooltip: 'Favoris',
    onPressed: () => db.toggle('fav', b.id),
    icon: AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: db.has('fav', b.id)
          ? const Icon(
              Icons.favorite,
              key: ValueKey(1),
              color: Color(0xffdd7999),
            )
          : const Icon(Icons.favorite_border),
    ),
  ),
);
Widget rowBook(BuildContext c, Book b, {String? sub}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: InkWell(
    onTap: () => go(c, Detail(b)),
    child: Row(
      children: [
        cover(b, 62),
        gap(14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(b.title, 17),
              gap(5),
              Text(
                sub ?? '${b.genre} · ${b.minutes} min',
                style: TextStyle(color: accent(c), fontSize: 13),
              ),
              if (db.has('history', b.id)) ...[gap(7), meter(db.progress(b))],
            ],
          ),
        ),
        fav(b),
      ],
    ),
  ),
);
Widget meter(double value) => TweenAnimationBuilder<double>(
  tween: Tween(begin: 0, end: value),
  duration: const Duration(milliseconds: 450),
  builder: (_, v, child) => LinearProgressIndicator(
    value: v,
    borderRadius: BorderRadius.circular(8),
    minHeight: 6,
  ),
);
Widget rail(BuildContext c, Iterable<Book> books) => SizedBox(
  height: 211,
  child: ListView(
    scrollDirection: Axis.horizontal,
    children: [
      for (final b in books)
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: InkWell(
            onTap: () => go(c, Detail(b)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                cover(b),
                gap(6),
                SizedBox(
                  width: 122,
                  child: Text(
                    b.genre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  ),
);
