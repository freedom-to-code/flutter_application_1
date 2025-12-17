import 'package:flutter/material.dart';
import 'package:english_words/english_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show Notifier, NotifierProvider, ProviderScope, ConsumerWidget, WidgetRef;

// ============================================
// 1️⃣ 定义 Provider（状态管理的核心）
// ============================================

// 使用 NotifierProvider（Riverpod 3.0 推荐的方式）
final counterProvider = NotifierProvider<StateNotifier, PageState>(
  StateNotifier.new,
);

// 1.5 定义状态类（解决 Record 修改麻烦的问题）
class PageState {
  final int count;
  final WordPair word;
  final List<WordPair> favorites;
  final int selectedIndex;

  const PageState({
    required this.count,
    required this.word,
    required this.favorites,
    required this.selectedIndex,
  });

  // copyWith 方法：只修改需要改的属性，其他保持不变
  PageState copyWith({
    int? count,
    WordPair? word,
    List<WordPair>? favorites,
    int? selectedIndex,
  }) {
    return PageState(
      count: count ?? this.count,
      word: word ?? this.word,
      favorites: favorites ?? this.favorites,
      selectedIndex: selectedIndex ?? this.selectedIndex,
    );
  }
}

// Notifier 类：封装状态和业务逻辑
class StateNotifier extends Notifier<PageState> {
  @override
  PageState build() {
    return PageState(
        count: 0, word: WordPair.random(), favorites: [], selectedIndex: 0);
  }

  // 使用 copyWith，代码更整洁，不需要重复抄写其他变量
  void increment() => state = state.copyWith(count: state.count + 1);
  void decrement() => state = state.copyWith(count: state.count - 1);

  // 重置
  void reset() => state = state.copyWith(word: WordPair.random());

  // 只换单词
  void getNextWord() => state = state.copyWith(word: WordPair.random());

  // 切换收藏状态（示例功能）
  void toggleFavorite() {
    final currentWord = state.word;
    final currentFavorites = List<WordPair>.from(state.favorites); // 复制列表

    if (currentFavorites.contains(currentWord)) {
      currentFavorites.remove(currentWord);
    } else {
      currentFavorites.add(currentWord);
    }

    state = state.copyWith(favorites: currentFavorites);
  }

  void updateSelectedIndex(int index) {
    state = state.copyWith(selectedIndex: index);
  }
}

// ============================================
// 2️⃣ 入口：用 ProviderScope 包裹整个应用
// ============================================

void main() {
  runApp(
    // ProviderScope 是 Riverpod 的根，必须包裹整个应用
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'wgk Riverpod Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.lime),
      ),
      home: const Page(title: 'Riverpod Counter'),
    );
  }
}

// ============================================
// 3️⃣ 使用 ConsumerWidget 替代 StatefulWidget
// ============================================

// 之前：class Page extends StatefulWidget
// 现在：class Page extends ConsumerWidget
//
// ConsumerWidget 可以通过 ref 访问任何 Provider
class Page extends ConsumerWidget {
  const Page({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 📌 ref.watch() - 监听状态变化，状态改变时自动重建
    final state = ref.watch(counterProvider);
    var selectedIndex = state.selectedIndex;

    Widget mainPage;
    switch (selectedIndex) {
      case 0:
        mainPage = const Home();
        break;
      case 1:
        mainPage = const FavoriteListPage();
        break;
      default:
        throw Exception('no widget for $selectedIndex');
    }

    return LayoutBuilder(builder: (context, constraints) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: Text(title),
          actions: [
            // 重置按钮
            IconButton(
              onPressed: () => ref.read(counterProvider.notifier).reset(),
              icon: const Icon(Icons.refresh),
              tooltip: 'Reset',
            ),
          ],
        ),
        body: Row(
          children: [
            SafeArea(
                child: NavMenu(
              selectedIndex: selectedIndex,
              onSelected:
                  ref.read(counterProvider.notifier).updateSelectedIndex,
              extended: constraints.maxWidth >= 600,
            )),
            Expanded(
                child: Container(
              color: Colors.white70,
              child: mainPage,
            ))
          ],
        ),
        floatingActionButton: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // 增加按钮
            FloatingActionButton(
              heroTag: 'increment',
              // 📌 ref.read() - 只读取一次，不监听变化（用于事件处理）
              onPressed: () => ref.read(counterProvider.notifier).increment(),
              tooltip: 'Increment',
              child: const Icon(Icons.add),
            ),
            const SizedBox(height: 10),
            // 减少按钮（额外添加，展示 Riverpod 的灵活性）
            FloatingActionButton(
              heroTag: 'decrement',
              onPressed: () => ref.read(counterProvider.notifier).decrement(),
              tooltip: 'Decrement',
              child: const Icon(Icons.remove),
            ),
          ],
        ),
      );
    });
  }
}

class NavMenu extends StatelessWidget {
  const NavMenu({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.extended,
  });

  final int selectedIndex;
  final Function(int) onSelected;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      extended: extended,
      selectedIndex: selectedIndex,
      destinations: [
        NavigationRailDestination(
          icon: Icon(Icons.home),
          label: Text('Home'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.favorite),
          label: Text('Favorite'),
        ),
      ],
      onDestinationSelected: (index) {
        onSelected(index);
      },
    );
  }
}

class Home extends ConsumerWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(counterProvider);
    var word1 = state.word;
    var favorites = state.favorites;
    var icon =
        favorites.contains(word1) ? Icons.favorite : Icons.favorite_border;
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        const Text('You have pushed the button this many times:'),
        Text(
          '${state.count}', // 使用 state.count
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 20),
        BigCard(word: word1),
        const SizedBox(height: 20),
        Row(
          // mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              icon: Icon(icon),
              label: const Text('Toggle Favorite'),
              onPressed: () {
                ref.read(counterProvider.notifier).toggleFavorite();
              },
            ),
            ElevatedButton(
              onPressed: () {
                ref.read(counterProvider.notifier).getNextWord(); // 点击切换单词
              },
              child: Text('Next Word'),
            ),
          ],
        ),
      ],
    );
  }
}

class BigCard extends StatelessWidget {
  const BigCard({
    super.key,
    required this.word,
  });

  final WordPair word;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.displayMedium
        ?.copyWith(color: theme.colorScheme.onPrimary);
    return Card(
      color: theme.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Text(
          word.asPascalCase, // 显示单词
          style: style,
        ),
      ),
    );
  }
}

class FavoriteListPage extends ConsumerWidget {
  const FavoriteListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(counterProvider);
    var list = state.favorites;
    return ListView(
        children: list
            .map((e) => ListTile(
                  title: Text(e.asPascalCase),
                  hoverColor: Colors.orange,
                  tileColor: Colors.black12,
                  leading: Icon(Icons.favorite),
                  onTap: () {},
                ))
            .toList());
  }
}
