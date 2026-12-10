import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class Post {
  final int userId;
  final int id;
  final String title;
  final String body;

  Post({
    required this.userId,
    required this.id,
    required this.title,
    required this.body,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      userId: json['userId'],
      id: json['id'],
      title: json['title'],
      body: json['body'],
    );
  }
}

abstract class PaginationViewModel extends ChangeNotifier {
  int get currentPage;
  int get pageSize;
  int get totalItems;
  int get totalPages;
  bool get hasNextPage;
  bool get hasPreviousPage;

  void nextPage();
  void previousPage();
  void goToPage(int page);
}

class PostViewModel extends PaginationViewModel {
  List<Post> _posts = [];
  String _errorMessage = '';
  bool _isLoading = false;
  int _currentPage = 0;
  final int _pageSize = 10;
  int _totalItems = 0;

  List<Post> get posts => _posts;
  String get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  @override
  int get currentPage => _currentPage;
  @override
  int get pageSize => _pageSize;
  @override
  int get totalItems => _totalItems;
  @override
  int get totalPages => _totalItems > 0 ? (_totalItems / _pageSize).ceil() : 0;
  @override
  bool get hasNextPage => _currentPage < totalPages - 1;
  @override
  bool get hasPreviousPage => _currentPage > 0;

  Future<void> fetchPosts({int? page}) async {
    _currentPage = page ?? _currentPage;
    _isLoading = true;
    _errorMessage = '';
    _posts = [];
    notifyListeners();

    try {
      final start = _currentPage * _pageSize;
      final uri = Uri.parse('https://jsonplaceholder.typicode.com/posts')
          .replace(
            queryParameters: {
              '_start': start.toString(),
              '_limit': _pageSize.toString(),
            },
          );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final List<dynamic> jsonData = json.decode(response.body);
        _posts = jsonData.map((json) => Post.fromJson(json)).toList();

        final totalCountHeader = response.headers['x-total-count'];
        if (totalCountHeader != null) {
          _totalItems = int.tryParse(totalCountHeader) ?? 0;
        }

        _isLoading = false;
        notifyListeners();
      } else {
        _errorMessage = 'Failed to load posts: ${response.statusCode}';
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void nextPage() {
    if (hasNextPage) {
      fetchPosts(page: _currentPage + 1);
    }
  }

  @override
  void previousPage() {
    if (hasPreviousPage) {
      fetchPosts(page: _currentPage - 1);
    }
  }

  @override
  void goToPage(int page) {
    if (page >= 0 && page < totalPages) {
      fetchPosts(page: page);
    }
  }
}

class Pagination extends StatelessWidget {
  final PaginationViewModel viewModel;

  const Pagination({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, child) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: viewModel.currentPage > 0
                    ? () => viewModel.goToPage(0)
                    : null,
                icon: const Icon(Icons.first_page),
                tooltip: 'First page',
              ),
              IconButton(
                onPressed: viewModel.hasPreviousPage
                    ? viewModel.previousPage
                    : null,
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous',
              ),
              const SizedBox(width: 16),
              Text(
                'Page ${viewModel.currentPage + 1} of ${viewModel.totalPages} (${viewModel.totalItems} total items)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(width: 16),
              IconButton(
                onPressed: viewModel.hasNextPage ? viewModel.nextPage : null,
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next',
              ),
              IconButton(
                onPressed: viewModel.hasNextPage
                    ? () => viewModel.goToPage(viewModel.totalPages - 1)
                    : null,
                icon: const Icon(Icons.last_page),
                tooltip: 'Last page',
              ),
            ],
          ),
        );
      },
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        // This is the theme of your application.
        //
        // TRY THIS: Try running your application with "flutter run". You'll see
        // the application has a purple toolbar. Then, without quitting the app,
        // try changing the seedColor in the colorScheme below to Colors.green
        // and then invoke "hot reload" (save your changes or press the "hot
        // reload" button in a Flutter-supported IDE, or press "r" if you used
        // the command line to start the app).
        //
        // Notice that the counter didn't reset back to zero; the application
        // state is not lost during the reload. To reset the state, use hot
        // restart instead.
        //
        // This works for code too, not just values: Most code changes can be
        // tested with just a hot reload.
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;
  final PostViewModel _postViewModel = PostViewModel();

  void _incrementCounter() {
    setState(() {
      // This call to setState tells the Flutter framework that something has
      // changed in this State, which causes it to rerun the build method below
      // so that the display can reflect the updated values. If we changed
      // _counter without calling setState(), then the build method would not be
      // called again, and so nothing would appear to happen.
      _counter++;
    });
  }

  void _decrementCounter() {
    setState(() {
      _counter--;
    });
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Confirm Delete Post"),
          content: const Text(
            "Are you sure you want to delete the selected Post?",
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("No"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _postViewModel.fetchPosts(page: 0);
              },
              child: const Text("Yes"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            // Column is also a layout widget. It takes a list of children and
            // arranges them vertically. By default, it sizes itself to fit its
            // children horizontally, and tries to be as tall as its parent.
            //
            // Column has various properties to control how it sizes itself and
            // how it positions its children. Here we use mainAxisAlignment to
            // center the children vertically; the main axis here is the vertical
            // axis because Columns are vertical (the cross axis would be
            // horizontal).
            //
            // TRY THIS: Invoke "debug painting" (choose the "Toggle Debug Paint"
            // action in the IDE, or press "p" in the console), to see the
            // wireframe for each widget.
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('You have pushed the button this many times:'),
              Text(
                '$_counter',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              ListenableBuilder(
                listenable: _postViewModel,
                builder: (context, child) {
                  if (_postViewModel.isLoading) {
                    return const CircularProgressIndicator();
                  } else if (_postViewModel.errorMessage.isNotEmpty) {
                    return Text(
                      _postViewModel.errorMessage,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    );
                  } else if (_postViewModel.posts.isNotEmpty) {
                    return Expanded(
                      child: Column(
                        children: [
                          Card(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.vertical,
                                child: DataTable(
                                  columns: const [
                                    DataColumn(label: Text('ID')),
                                    DataColumn(label: Text('User ID')),
                                    DataColumn(label: Text('Title')),
                                    DataColumn(label: Text('Body')),
                                  ],
                                  rows: _postViewModel.posts.map((post) {
                                    return DataRow(
                                      cells: [
                                        DataCell(Text(post.id.toString())),
                                        DataCell(Text(post.userId.toString())),
                                        DataCell(
                                          SizedBox(
                                            width: 200,
                                            child: Text(
                                              post.title,
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 2,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 300,
                                            child: Text(
                                              post.body,
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 3,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ),
                          Pagination(viewModel: _postViewModel),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            onPressed: _showDeleteDialog,
            label: const Text('Delete Post'),
            icon: const Icon(Icons.delete),
            backgroundColor: Colors.red,
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: _incrementCounter,
            tooltip: 'Increment',
            child: const Icon(Icons.add),
          ),
          FloatingActionButton(
            onPressed: _decrementCounter,
            tooltip: 'Decrement',
            child: const Icon(Icons.remove),
          ),
        ],
      ),
    );
  }
}
